/* Six sorts, same algorithms, LCG and checksum as क्रमणम्.t1. usage: sorts ALG N */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
typedef uint64_t u64;
static void fill(u64 *a, u64 n){ u64 x=12345; for(u64 i=0;i<n;i++){ x=(x*1103515245u+12345u)&2147483647u; a[i]=x; } }
static void check(u64 *a, u64 n){ u64 ok=1,s=0; for(u64 i=0;i<n;i++){ s+=a[i]*(i+1); if(i>0&&a[i-1]>a[i]) ok=0; } printf("%llu %llu\n",(unsigned long long)ok,(unsigned long long)s); }
static void swp(u64 *a,u64 i,u64 j){ u64 t=a[i]; a[i]=a[j]; a[j]=t; }
static void bubble(u64 *a,u64 n){ int ch=1; u64 lim=n; while(ch){ ch=0; for(u64 k=1;k<lim;k++){ if(a[k-1]>a[k]){ swp(a,k-1,k); ch=1; } } lim--; } }
static void selection(u64 *a,u64 n){ for(u64 i=0;i<n;i++){ u64 m=i; for(u64 j=i+1;j<n;j++) if(a[j]<a[m]) m=j; swp(a,i,m); } }
static void insertion(u64 *a,u64 n){ for(u64 i=1;i<n;i++){ u64 key=a[i], j=i; while(j>0&&a[j-1]>key){ a[j]=a[j-1]; j--; } a[j]=key; } }
static void merge(u64 *a,u64 n){ u64 *t=calloc(n,8); for(u64 w=1;w<n;w*=2){ for(u64 lo=0;lo<n;lo+=2*w){ u64 mid=lo+w>n?n:lo+w, hi=mid+w>n?n:mid+w, i=lo,j=mid; for(u64 k=lo;k<hi;k++){ if(i<mid&&(j>=hi||!(a[j]<a[i]))) t[k]=a[i++]; else t[k]=a[j++]; } } for(u64 p=0;p<n;p++) a[p]=t[p]; } free(t); }
static void quick(u64 *a,u64 lo,u64 hi){ if(hi-lo<2) return; u64 mid=lo+(hi-lo)/2, last=hi-1; swp(a,mid,last); u64 piv=a[last], st=lo; for(u64 k=lo;k<last;k++) if(a[k]<piv){ swp(a,k,st); st++; } swp(a,st,last); quick(a,lo,st); quick(a,st+1,hi); }
static void sift(u64 *a,u64 root,u64 end){ for(;;){ u64 c=2*root+1; if(c>=end) return; u64 b=root; if(a[b]<a[c]) b=c; if(c+1<end&&a[b]<a[c+1]) b=c+1; if(b==root) return; swp(a,root,b); root=b; } }
static void heap(u64 *a,u64 n){ for(u64 s=n/2;s>0;){ s--; sift(a,s,n);} for(u64 e=n;e>1;){ e--; swp(a,0,e); sift(a,0,e);} }
int main(int c,char**v){ int alg=atoi(v[1]); u64 n=strtoull(v[2],0,10); u64 *a=calloc(n,8); fill(a,n);
 switch(alg){case 1:bubble(a,n);break;case 2:selection(a,n);break;case 3:insertion(a,n);break;case 4:merge(a,n);break;case 5:quick(a,0,n);break;case 6:heap(a,n);break;}
 check(a,n); return 0; }
