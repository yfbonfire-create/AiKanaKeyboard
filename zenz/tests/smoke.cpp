#include "aikana_zenz.h"
#include <cassert>
#include <cstdio>
#include <cstring>
#include <chrono>
#include <string>
int main(int argc,char **argv){
 assert(argc==2);void *e=aikana_zenz_create(argv[1]);assert(e);
 char output[8192];auto start=std::chrono::steady_clock::now();
 size_t n=aikana_zenz_rank(e,"はし","ご飯を食べるので", "橋\n箸\n端",output,sizeof(output),5000);
 printf("Zenz food context: %s\n",output);assert(n&&strstr(output,"箸"));assert(strncmp(output,"箸",strlen("箸"))==0);
 n=aikana_zenz_rank(e,"はし","川を渡るために", "箸\n橋\n端",output,sizeof(output),5000);
 printf("Zenz river context: %s\n",output);assert(n&&strncmp(output,"橋",strlen("橋"))==0);
 assert(aikana_zenz_rank(e,"", "", "橋\n箸",output,sizeof(output),5000)==0);
 assert(aikana_zenz_rank(e,"はし", "", "橋\n箸",output,2,5000)==0);
 assert(aikana_zenz_rank(e,"はし", "", "橋\n箸",output,sizeof(output),1)==0);
 std::string reading="きょうはあんどろいどのわいふぁいせっていをかくにんしてからぶるーとぅーすでおんがくをききながらさぎょうをつづけてさいごにゆーえすびーへほぞんします";
 std::string first="今日はAndroidのWi-Fi設定を確認してからBluetoothで音楽を聴きながら作業を続けて最後にUSBへ保存します";
 std::string second="今日はアンドロイドのワイファイ設定を確認してからブルートゥースで音楽を聴きながら作業を続けて最後にユーエスビーへ保存します";
 n=aikana_zenz_rank(e,reading.c_str(),"端末の使い方を説明します。",(first+"\n"+second).c_str(),output,sizeof(output),5000);
 assert(n&&strstr(output,first.c_str())&&strstr(output,second.c_str()));
 printf("REAL_ZENZ_LONG_MIXED_SENTENCE_PASS %zu reading bytes, %zu output bytes\n",reading.size(),n);
 printf("REAL_ZENZ_CONTEXT_RERANKING_AND_FALLBACK_PASS %.0fms\n",std::chrono::duration<double,std::milli>(std::chrono::steady_clock::now()-start).count());
 aikana_zenz_destroy(e);
}
