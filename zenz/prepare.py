#!/usr/bin/env python3
"""Pinned model and CPU backend build shared by the mobile adapters."""
import argparse,hashlib,os,shutil,subprocess,tarfile
from pathlib import Path
LLAMA_REV='10131b23ee0dbd9d03dfc618cec9fe3402919277'
MODEL_REV='42cab8392a3727d1cf80932cf2275b7d523fbb9f'
MODEL_SHA='00c64b3d318045a708d0cad5434faccab10f5481a49e6362864551fd0995fa58'

def fetch(url,path,sha=None):
    path.parent.mkdir(parents=True,exist_ok=True)
    if not path.exists():
        tmp=path.with_suffix('.download')
        subprocess.run(['curl','-fsSL','--retry','2','--connect-timeout','20','--max-time','240',url,'-o',str(tmp)],check=True)
        tmp.replace(path)
    if sha and hashlib.sha256(path.read_bytes()).hexdigest()!=sha:raise RuntimeError('Checksum mismatch: '+str(path))

def main():
    parser=argparse.ArgumentParser();parser.add_argument('action',choices=['fetch','ios','host']);parser.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[1]);parser.add_argument('--cache',type=Path,default=Path('.zenz-cache'))
    args=parser.parse_args();root=args.root.resolve();cache=args.cache.resolve();cache.mkdir(parents=True,exist_ok=True)
    archive=cache/'llama.tar.gz'
    fetch(f'https://codeload.github.com/azooKey/llama.cpp/tar.gz/{LLAMA_REV}',archive)
    source=cache/('llama.cpp-'+LLAMA_REV)
    if not source.is_dir():
        with tarfile.open(archive) as tar:tar.extractall(cache,filter='data')
    model=root/'ZenzResources/zenz-v3.2-xsmall-q5.gguf'
    fetch(f'https://huggingface.co/Miwa-Keita/zenz-v3.2-xsmall-gguf/resolve/{MODEL_REV}/ggml-model-Q5_K_M.gguf',model,MODEL_SHA)
    shutil.copy(source/'LICENSE',model.parent/'llama-LICENSE.txt')
    (model.parent/'Zenz-NOTICE.txt').write_text(f'Zenz v3.2 xsmall Q5_K_M by Miwa Keita\nhttps://huggingface.co/Miwa-Keita/zenz-v3.2-xsmall-gguf\nModel revision: {MODEL_REV}\nSHA-256: {MODEL_SHA}\nModel license: CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/\nModel weights are redistributed unchanged. Candidate scoring adapter is developed for AiKana.\nllama.cpp / azooKey fork, MIT license, revision {LLAMA_REV}; see llama-LICENSE.txt.\n')
    if args.action=='fetch':return
    build=cache/args.action
    command=['cmake','-S',str(root/'zenz/native'),'-B',str(build),'-DCMAKE_BUILD_TYPE=Release','-DLLAMA_SOURCE='+str(source)]
    if args.action=='ios':command+=['-DCMAKE_SYSTEM_NAME=iOS','-DCMAKE_OSX_SYSROOT=iphoneos','-DCMAKE_OSX_ARCHITECTURES=arm64','-DCMAKE_OSX_DEPLOYMENT_TARGET=16.0','-DCMAKE_C_FLAGS=-fapplication-extension','-DCMAKE_CXX_FLAGS=-fapplication-extension']
    subprocess.run(command,check=True)
    subprocess.run(['cmake','--build',str(build),'--target','aikana_zenz' if args.action=='ios' else 'zenz_smoke','--parallel','3'],check=True)
    if args.action=='ios':
        libraries=sorted(str(p) for p in build.rglob('*.a'))
        subprocess.run(['xcrun','libtool','-static','-o',str(model.parent/'libAiKanaZenz.a'),*libraries],check=True)
    else:subprocess.run([str(build/'zenz_smoke'),str(model)],check=True)
if __name__=='__main__':main()
