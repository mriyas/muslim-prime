#include "llama.h"
#include <algorithm>
#include <memory>
#include <vector>
#include <string>
#include <mutex>

static std::string generate(const char *path,const std::string &prompt){
    static std::once_flag init;
    std::call_once(init, [](){ llama_backend_init(); });
    auto mp=llama_model_default_params();
    mp.n_gpu_layers=0;
    std::unique_ptr<llama_model,decltype(&llama_model_free)> model(
        llama_model_load_from_file(path,mp), llama_model_free);
    if(!model) return {};
    const auto *vocab=llama_model_get_vocab(model.get());
    std::vector<llama_token> ids(2736);
    int n=llama_tokenize(vocab,prompt.data(),prompt.size(),ids.data(),ids.size(),true,true);
    if(n<=0) return {};
    auto cp=llama_context_default_params();
    cp.n_threads=4;
    cp.n_threads_batch=4;
    cp.n_ctx=3072;
    cp.n_batch=256;
    cp.n_ubatch=128;
    std::unique_ptr<llama_context,decltype(&llama_free)> ctx(
        llama_init_from_model(model.get(),cp),llama_free);
    if(!ctx)return {};
    for(int pos=0;pos<n;pos+=256){
        auto batch=llama_batch_get_one(ids.data()+pos,std::min(256,n-pos));
        if(llama_decode(ctx.get(),batch))return {};
    }
    std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(
        llama_sampler_init_greedy(),llama_sampler_free);
    std::string out;
    for(int i=0;i<320;i++){
        auto token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
        if(llama_vocab_is_eog(vocab,token)) return out;
        char buf[512];
        int size=llama_token_to_piece(vocab,token,buf,sizeof(buf),0,false);
        if(size<0)return {};
        out.append(buf,size);
        if(llama_decode(ctx.get(),llama_batch_get_one(&token,1))) return {};
    }
    return {}; // Don't use truncated answers.
}
#ifdef __ANDROID__
#include <jni.h>
extern "C" JNIEXPORT jbyteArray JNICALL
Java_app_muslimprime_study_MainActivity_generateAnswer(JNIEnv* env,jobject,jstring file,jbyteArray input){
    auto path=env->GetStringUTFChars(file,nullptr);
    if(!path)return nullptr;
    std::string result;
    try{
        std::string prompt(env->GetArrayLength(input),' ');
        env->GetByteArrayRegion(input,0,prompt.size(),reinterpret_cast<jbyte*>(prompt.data()));
        result=generate(path,prompt);
    }catch(...){result.clear();}
    env->ReleaseStringUTFChars(file,path);
    if(result.empty())return nullptr;
    auto bytes=env->NewByteArray(result.size());
    if(bytes)env->SetByteArrayRegion(bytes,0,result.size(),reinterpret_cast<const jbyte*>(result.data()));
    return bytes;
}
#else
#include <iostream>
int main(int argc,char** argv){
    if(argc!=2)return 1;
    std::string prompt(std::istreambuf_iterator<char>(std::cin),{});
    std::cout<<generate(argv[1],prompt)<<std::endl;
}
#endif
