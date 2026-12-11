// Six sorts, same algorithms, LCG and checksum as क्रमणम्.t1. usage: sorts ALG N
fn fill(a:&mut [u64]){ let mut x:u64=12345; for v in a.iter_mut(){ x=(x.wrapping_mul(1103515245).wrapping_add(12345))&2147483647; *v=x; } }
fn check(a:&[u64]){ let mut ok=1u64; let mut s=0u64; for i in 0..a.len(){ s=s.wrapping_add(a[i].wrapping_mul(i as u64+1)); if i>0&&a[i-1]>a[i]{ok=0;} } println!("{} {}",ok,s); }
fn bubble(a:&mut [u64]){ let mut ch=true; let mut lim=a.len(); while ch { ch=false; for k in 1..lim { if a[k-1]>a[k]{ a.swap(k-1,k); ch=true; } } lim-=1; } }
fn selection(a:&mut [u64]){ let n=a.len(); for i in 0..n { let mut m=i; for j in i+1..n { if a[j]<a[m]{m=j;} } a.swap(i,m); } }
fn insertion(a:&mut [u64]){ for i in 1..a.len(){ let key=a[i]; let mut j=i; while j>0&&a[j-1]>key { a[j]=a[j-1]; j-=1; } a[j]=key; } }
fn merge(a:&mut [u64]){ let n=a.len(); let mut t=vec![0u64;n]; let mut w=1; while w<n { let mut lo=0; while lo<n { let mid=(lo+w).min(n); let hi=(mid+w).min(n); let (mut i,mut j)=(lo,mid); for k in lo..hi { if i<mid&&(j>=hi||!(a[j]<a[i])) { t[k]=a[i]; i+=1; } else { t[k]=a[j]; j+=1; } } lo=hi; } a.copy_from_slice(&t); w*=2; } }
fn quick(a:&mut [u64],lo:usize,hi:usize){ if hi-lo<2 {return;} let mid=lo+(hi-lo)/2; let last=hi-1; a.swap(mid,last); let piv=a[last]; let mut st=lo; for k in lo..last { if a[k]<piv { a.swap(k,st); st+=1; } } a.swap(st,last); quick(a,lo,st); quick(a,st+1,hi); }
fn sift(a:&mut [u64],mut root:usize,end:usize){ loop { let c=2*root+1; if c>=end {return;} let mut b=root; if a[b]<a[c]{b=c;} if c+1<end&&a[b]<a[c+1]{b=c+1;} if b==root {return;} a.swap(root,b); root=b; } }
fn heap(a:&mut [u64]){ let n=a.len(); let mut s=n/2; while s>0 { s-=1; sift(a,s,n);} let mut e=n; while e>1 { e-=1; a.swap(0,e); sift(a,0,e);} }
fn main(){ let v:Vec<String>=std::env::args().collect(); let alg:u32=v[1].parse().unwrap(); let n:usize=v[2].parse().unwrap(); let mut a=vec![0u64;n]; fill(&mut a);
 match alg {1=>bubble(&mut a),2=>selection(&mut a),3=>insertion(&mut a),4=>merge(&mut a),5=>quick(&mut a,0,n),6=>heap(&mut a),_=>{}} check(&a); }
