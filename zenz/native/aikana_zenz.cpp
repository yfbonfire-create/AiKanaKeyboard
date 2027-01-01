#include "aikana_zenz.h"
#include "llama.h"
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstring>
#include <limits>
#include <memory>
#include <mutex>
#include <string>
#include <vector>
namespace {
thread_local std::string error;
using Clock=std::chrono::steady_clock;
struct Engine {
    llama_model *model=nullptr;
    llama_context *ctx=nullptr;
    std::atomic<bool> cancelled{false};
    Clock::time_point deadline;
    ~Engine(){if(ctx)llama_free(ctx);if(model)llama_model_free(model);}
};
bool abort_eval(void *p){auto *e=static_cast<Engine*>(p);return e->cancelled.load()||Clock::now()>=e->deadline;}
std::vector<llama_token> tokenize(Engine *e,const std::string &s,bool bos=false){
    const auto *v=llama_model_get_vocab(e->model);
    int n=llama_tokenize(v,s.data(),int(s.size()),nullptr,0,bos,false);
    if(n>=0)return {};
    std::vector<llama_token> result(-n);
    n=llama_tokenize(v,s.data(),int(s.size()),result.data(),int(result.size()),bos,false);
    if(n<0)return {};result.resize(n);return result;
}
std::string context_suffix(const char *input){
    std::string s=input?input:"";
    if(s.size()>384){size_t n=s.size()-384;while(n<s.size()&&(static_cast<unsigned char>(s[n])&0xc0)==0x80)++n;s=s.substr(n);}
    // Model control markers can only come from this adapter, not host text.
    for(size_t at=0;(at=s.find("\xee\xb8",at))!=std::string::npos;){s.erase(at,std::min(size_t(3),s.size()-at));}
    return s;
}
std::string katakana(const char *text){
    std::string out;const auto *p=reinterpret_cast<const unsigned char*>(text);
    while(*p){
        if(p[0]>=0xe0&&p[0]<=0xef&&p[1]&&p[2]){
            unsigned c=((p[0]&15)<<12)|((p[1]&63)<<6)|(p[2]&63);
            if(c>=0x3041&&c<=0x3096)c+=0x60;
            out+=char(0xe0|(c>>12));out+=char(0x80|((c>>6)&63));out+=char(0x80|(c&63));p+=3;
        }else{out+=char(*p++);}
    }return out;
}
float logprob(const float *logits,int n,llama_token token){
    float top=*std::max_element(logits,logits+n);double sum=0;
    for(int i=0;i<n;i++)sum+=std::exp(double(logits[i]-top));
    return logits[token]-top-float(std::log(sum));
}
}
extern "C" void *aikana_zenz_create(const char *path){
    error.clear();if(!path){error="No model path";return nullptr;}
    static std::once_flag once;std::call_once(once,[]{llama_backend_init();});
    std::unique_ptr<Engine> e(new Engine);
    auto mp=llama_model_default_params();mp.n_gpu_layers=0;mp.use_mmap=true;
    e->model=llama_model_load_from_file(path,mp);
    if(!e->model){error="Cannot load Zenz model";return nullptr;}
    auto cp=llama_context_default_params();cp.n_ctx=512;cp.n_batch=512;cp.n_ubatch=64;
    cp.n_threads=2;cp.n_threads_batch=2;cp.no_perf=true;cp.offload_kqv=false;
    e->ctx=llama_init_from_model(e->model,cp);
    if(!e->ctx){error="Cannot initialize Zenz context";return nullptr;}
    llama_set_abort_callback(e->ctx,abort_eval,e.get());return e.release();
}
extern "C" void aikana_zenz_destroy(void *p){delete static_cast<Engine*>(p);}
extern "C" void aikana_zenz_cancel(void *p){if(p)static_cast<Engine*>(p)->cancelled.store(true);}
extern "C" const char *aikana_zenz_error(){return error.c_str();}
extern "C" size_t aikana_zenz_rank(void *p,const char *reading,const char *context,const char *candidates,char *out,size_t cap,int budget){
    error.clear();if(out&&cap)out[0]=0;
    if(!p||!reading||!candidates||!out||cap<2||std::strlen(reading)>768||std::strlen(candidates)>16384)return 0;
    if(std::strstr(reading,"\xee\xb8")||std::strstr(candidates,"\xee\xb8"))return 0;
    Engine *e=static_cast<Engine*>(p);e->cancelled.store(false);e->deadline=Clock::now()+std::chrono::milliseconds(std::max(1,std::min(5000,budget)));
    std::vector<std::string> options;std::string all=candidates;
    size_t at=0;
    while(at<all.size()&&options.size()<8){size_t end=all.find('\n',at);if(end==std::string::npos)end=all.size();
        std::string item=all.substr(at,end-at);at=end+1;
        if(!item.empty()&&item.size()<=1536&&item.find('\r')==std::string::npos&&std::find(options.begin(),options.end(),item)==options.end())options.push_back(item);
    }
    if(options.size()<2||!*reading)return 0;
    std::string prompt="\xee\xb8\x82"+context_suffix(context)+"\xee\xb8\x80"+katakana(reading)+"\xee\xb8\x81";
    const auto prefix=tokenize(e,prompt);if(prefix.empty()||prefix.size()>384)return 0;
    llama_kv_cache_clear(e->ctx);
    auto prefix_copy=prefix;
    if(llama_decode(e->ctx,llama_batch_get_one(prefix_copy.data(),int(prefix_copy.size())))!=0){error="Zenz prefix timed out";return 0;}
    int vocab=llama_vocab_n_tokens(llama_model_get_vocab(e->model));
    const float *last=llama_get_logits_ith(e->ctx,-1);if(!last)return 0;
    std::vector<float> first_logits(last,last+vocab);
    std::vector<std::pair<double,size_t>> scored;
    for(size_t i=0;i<options.size();i++){
        if(abort_eval(e)){error="Zenz budget exceeded";return 0;}
        auto tokens=tokenize(e,options[i]);if(tokens.empty()||tokens.size()>192)return 0;
        tokens.push_back(llama_vocab_eos(llama_model_get_vocab(e->model)));
        if(prefix.size()+tokens.size()>llama_n_ctx(e->ctx))return 0;
        llama_kv_cache_seq_rm(e->ctx,0,int(prefix.size()),-1);
        double score=logprob(first_logits.data(),vocab,tokens[0]);
        // Evaluate all candidate tokens once and gather per-position probabilities.
        auto batch=llama_batch_init(int(tokens.size()-1),0,1);
        batch.n_tokens=int(tokens.size()-1);
        for(int j=0;j<batch.n_tokens;j++){
            batch.token[j]=tokens[j];batch.pos[j]=int(prefix.size())+j;batch.n_seq_id[j]=1;batch.seq_id[j][0]=0;batch.logits[j]=true;
        }
        int rc=llama_decode(e->ctx,batch);llama_batch_free(batch);
        if(rc!=0){error="Zenz candidate timed out";return 0;}
        for(size_t j=1;j<tokens.size();j++){
            const float *logits=llama_get_logits_ith(e->ctx,int(j-1));if(!logits)return 0;
            score+=logprob(logits,vocab,tokens[j]);
        }
        if(!std::isfinite(score))return 0;
        scored.emplace_back(score,i);
    }
    std::stable_sort(scored.begin(),scored.end(),[](auto a,auto b){return a.first>b.first;});
    std::string result;
    for(auto item:scored){if(!result.empty())result+='\n';result+=options[item.second];}
    if(result.size()+1>cap)return 0;
    std::memcpy(out,result.c_str(),result.size()+1);return result.size();
}
