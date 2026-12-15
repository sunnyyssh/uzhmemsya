#include <mach-o/dyld.h>
#include <limits.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <stdio.h>
int main(int argc,char **argv){
 char bin[PATH_MAX],dir[PATH_MAX],path[PATH_MAX];
 uint32_t size=sizeof(bin);
 if(_NSGetExecutablePath(bin,&size)||!realpath(bin,dir))return 1;
 char *end=strrchr(dir,'/');
 if(!end)return 1;
 *end=0;
 if(snprintf(bin,sizeof bin,"%s/Godot",dir)>=sizeof bin||snprintf(path,sizeof path,"%s/../Resources/Flat",dir)>=sizeof path)return 1;
 if(argc==2&&!strcmp(argv[1],"--selftest"))
    execl(bin,bin,"--path",path,"--headless","--fixed-fps","60","--script","lease_check.gd","--quit-after","6000",NULL);
 else execl(bin,bin,"--path",path,NULL);
 perror("Godot"); return 1;
}
