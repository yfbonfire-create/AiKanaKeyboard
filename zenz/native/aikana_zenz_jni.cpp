#include <jni.h>
#include "aikana_zenz.h"
#include <string>
static std::string bytes(JNIEnv *env,jbyteArray value){
 if(!value)return "";jsize n=env->GetArrayLength(value);std::string s(n,'\0');
 env->GetByteArrayRegion(value,0,n,reinterpret_cast<jbyte*>(&s[0]));return s;
}
extern "C" JNIEXPORT jlong JNICALL Java_jp_aikana_android_ZenzEngine_nativeCreate(JNIEnv *env,jclass,jbyteArray path){
 auto p=bytes(env,path);return reinterpret_cast<jlong>(aikana_zenz_create(p.c_str()));
}
extern "C" JNIEXPORT void JNICALL Java_jp_aikana_android_ZenzEngine_nativeDestroy(JNIEnv*,jclass,jlong h){aikana_zenz_destroy(reinterpret_cast<void*>(h));}
extern "C" JNIEXPORT jbyteArray JNICALL Java_jp_aikana_android_ZenzEngine_nativeRank(JNIEnv *env,jclass,jlong h,jbyteArray reading,jbyteArray context,jbyteArray values){
 auto r=bytes(env,reading),c=bytes(env,context),v=bytes(env,values);char out[16384];
 size_t n=aikana_zenz_rank(reinterpret_cast<void*>(h),r.c_str(),c.c_str(),v.c_str(),out,sizeof(out),r.size()>144?1800:1000);
 auto result=env->NewByteArray(jsize(n));if(n)env->SetByteArrayRegion(result,0,jsize(n),reinterpret_cast<jbyte*>(out));return result;
}
