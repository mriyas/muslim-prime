#include <jni.h>
#include <string>
#include <vector>
#include "whisper.h"

extern "C" JNIEXPORT jbyteArray JNICALL
Java_app_muslimprime_study_MainActivity_transcribe(JNIEnv *env, jobject,
 jstring path, jstring language, jshortArray pcm) {
    auto p = whisper_context_default_params();
    p.use_gpu = false;
    auto file=env->GetStringUTFChars(path,nullptr);
    auto *ctx=whisper_init_from_file_with_params(file,p);
    env->ReleaseStringUTFChars(path,file);
    if (!ctx) return nullptr;
    auto lang=env->GetStringUTFChars(language,nullptr);
    auto params=whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    params.language=lang;
    params.n_threads=4;
    params.translate=false;
    params.no_context=true;
    params.no_timestamps=true;
    params.print_progress=params.print_realtime=params.print_timestamps=false;
    params.temperature_inc=0;
    int n=env->GetArrayLength(pcm);
    std::vector<float> audio(n);
    auto samples=env->GetShortArrayElements(pcm,nullptr);
    for(int i=0;i<n;i++)audio[i]=samples[i]/32768.f;
    env->ReleaseShortArrayElements(pcm,samples,JNI_ABORT);
    std::string result;
    if(whisper_full(ctx,params,audio.data(),n)==0){
        for(int i=0;i<whisper_full_n_segments(ctx);i++)
            result+=whisper_full_get_segment_text(ctx,i);
    }
    whisper_free(ctx);
    env->ReleaseStringUTFChars(language,lang);
    auto bytes=env->NewByteArray(result.size());
    env->SetByteArrayRegion(bytes,0,result.size(),reinterpret_cast<const jbyte*>(result.data()));
    return bytes;
}
