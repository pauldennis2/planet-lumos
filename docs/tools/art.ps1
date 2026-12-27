Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public class Img {
  public int W,H; public float[] P; // r,g,b,a straight 0..1
  public Img(int w,int h){W=w;H=h;P=new float[w*h*4];}
  public static Img Load(string f){ using(var s=new Bitmap(f)) using(var b=s.Clone(new Rectangle(0,0,s.Width,s.Height),PixelFormat.Format32bppArgb)){ var d=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); var q=new byte[d.Stride*d.Height]; Marshal.Copy(d.Scan0,q,0,q.Length); b.UnlockBits(d); var o=new Img(b.Width,b.Height); for(int i=0;i<o.W*o.H;i++){o.P[i*4]=q[i*4+2]/255f;o.P[i*4+1]=q[i*4+1]/255f;o.P[i*4+2]=q[i*4]/255f;o.P[i*4+3]=q[i*4+3]/255f;} return o; } }
  public void Save(string f){ using(var b=new Bitmap(W,H,PixelFormat.Format32bppArgb)){ var q=new byte[W*H*4]; for(int i=0;i<W*H;i++){q[i*4+2]=B(P[i*4]);q[i*4+1]=B(P[i*4+1]);q[i*4]=B(P[i*4+2]);q[i*4+3]=B(P[i*4+3]);} var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(q,0,d.Scan0,q.Length); b.UnlockBits(d); b.Save(f,ImageFormat.Png);} }
  static byte B(float v){return (byte)Math.Max(0,Math.Min(255,(int)(v*255+.5f)));}
  static float C(float v){return v<0?0:v>1?1:v;}
  // Remove magenta. glass: see-through parts well inside the shape stay solid and only lose their pink.
  public Img Key(bool glass){ var o=new Img(W,H); int n=W*H; var dist=new int[n]; var qu=new int[n]; int h=0,t=0; for(int i=0;i<n;i++)dist[i]=-1;
    Func<int,float> key=i=>Math.Min(P[i*4],P[i*4+2])-P[i*4+1];
    for(int x=0;x<W;x++)foreach(int i in new[]{x,(H-1)*W+x}) if(dist[i]<0&&key(i)>.6f){dist[i]=0;qu[t++]=i;}
    while(h<t){int i=qu[h++];int x=i%W,y=i/W; foreach(int j in new[]{x>0?i-1:-1,x<W-1?i+1:-1,y>0?i-W:-1,y<H-1?i+W:-1}) if(j>=0&&dist[j]<0&&key(j)>.6f){dist[j]=0;qu[t++]=j;}}
    h=0; while(h<t){int i=qu[h++]; if(dist[i]>=8)continue; int x=i%W,y=i/W; foreach(int j in new[]{x>0?i-1:-1,x<W-1?i+1:-1,y>0?i-W:-1,y<H-1?i+W:-1}) if(j>=0&&dist[j]<0){dist[j]=dist[i]+1;qu[t++]=j;}}
    for(int i=0;i<n;i++){ float r=P[i*4],g=P[i*4+1],b=P[i*4+2],k=Math.Max(0,key(i)); float a=1;
      if(dist[i]==0||(k>.6f)) a=0; else if(!glass||dist[i]>0){ a=k<.05f?1:1-k; if(a<.08f)a=0; if(a>0){r=C((r-(1-a))/a);g=C(g/a);b=C((b-(1-a))/a);} }
      float e=Math.Max(0,Math.Min(r,b)-g); r-=e; b-=e*.45f; g+=e*.15f;
      o.P[i*4]=r;o.P[i*4+1]=g;o.P[i*4+2]=b;o.P[i*4+3]=a; } return o; }
  public Img Map(Func<int,int,float[],float[]> f){var o=new Img(W,H); for(int y=0;y<H;y++)for(int x=0;x<W;x++){int i=(y*W+x)*4; var c=f(x,y,new[]{P[i],P[i+1],P[i+2],P[i+3]}); for(int k=0;k<4;k++)o.P[i+k]=C(c[k]);} return o;}
  // Area average of a source rectangle, premultiplied.
  public Img Resize(float sx,float sy,float sw,float sh,int w,int h){var o=new Img(w,h); for(int y=0;y<h;y++)for(int x=0;x<w;x++){ float x0=sx+sw*x/w,x1=sx+sw*(x+1)/w,y0=sy+sh*y/h,y1=sy+sh*(y+1)/h; double r=0,g=0,b=0,a=0,t=0; for(int v=(int)Math.Floor(y0);v<y1;v++)for(int u=(int)Math.Floor(x0);u<x1;u++){ double wt=(Math.Min(u+1,x1)-Math.Max(u,x0))*(Math.Min(v+1,y1)-Math.Max(v,y0)); if(wt<=0)continue; t+=wt; if(u<0||v<0||u>=W||v>=H)continue; int i=(v*W+u)*4; double pa=P[i+3]*wt; a+=pa;r+=P[i]*pa;g+=P[i+1]*pa;b+=P[i+2]*pa;} int j=(y*w+x)*4; if(a>0){o.P[j]=(float)(r/a);o.P[j+1]=(float)(g/a);o.P[j+2]=(float)(b/a);} o.P[j+3]=(float)(a/t);} return o;}
  public Img Sharpen(float k){var o=new Img(W,H); for(int y=0;y<H;y++)for(int x=0;x<W;x++){int i=(y*W+x)*4; o.P[i+3]=P[i+3]; for(int c=0;c<3;c++){float s=0,n=0; for(int v=-1;v<=1;v++)for(int u=-1;u<=1;u++){int X=x+u,Y=y+v; if(X<0||Y<0||X>=W||Y>=H)continue; int j=(Y*W+X)*4; s+=P[j+c]*P[j+3]; n+=P[j+3];} float m=n>0?s/n:P[i+c]; o.P[i+c]=C(P[i+c]+k*(P[i+c]-m));}} return o;}
  public string Box(){int a=W,b=H,c=0,d=0; for(int y=0;y<H;y++)for(int x=0;x<W;x++) if(P[(y*W+x)*4+3]>.1f){a=Math.Min(a,x);b=Math.Min(b,y);c=Math.Max(c,x);d=Math.Max(d,y);} return a+","+b+","+c+","+d;}
}
public static class Art {
  static float SS(float a,float b,float x){x=(x-a)/(b-a);x=x<0?0:x>1?1:x;return x*x*(3-2*x);}
  static float[] Lift(float[] c,float gamma,float gain){for(int k=0;k<3;k++)c[k]=(float)Math.Pow(Math.Max(0,c[k]),gamma)*gain;return c;}
  static float Warm(float[] c){return SS(.12f,.4f,c[0]-c[2])*SS(.3f,.75f,c[0]);}
  static float Cold(float[] c){return SS(.12f,.35f,c[2]-c[0])*SS(.4f,.8f,c[2]);}
  public static Img Planet(Img k,float glow){ return k.Map((x,y,c)=>{ if(c[3]<=0)return c; Lift(c,.82f,1.05f); float dx=(x-512)/377f,dy=(y-512)/377f; float r=(float)Math.Sqrt(dx*dx+dy*dy); float side=.35f+.65f*Math.Max(0,(-dx-dy)/1.414f/Math.Max(r,.01f)); float rim=SS(.86f,1f,r)*side*.55f; c[0]+=.55f*rim;c[1]+=.75f*rim;c[2]+=1f*rim; float g=glow*(1-SS(.05f,.42f,r)); c[0]+=g*1f*(c[0]+.12f);c[1]+=g*.85f*(c[1]+.12f);c[2]+=g*.5f*(c[2]+.1f); return c;}); }
  public static Img Lifted(Img k,float gamma,float gain){return k.Map((x,y,c)=>Lift(c,gamma,gain));}
  public static Img Ground(Img k,bool violet){return k.Map((x,y,c)=>{ float w=Warm(c),b=Cold(c); float keep=Math.Max(w,b); float l=(c[0]+c[1]+c[2])/3; for(int i=0;i<3;i++){float d=(c[i]*.4f+l*.6f)*.66f*(i==0?1.08f:i==1?.98f:.86f); c[i]=c[i]*keep+d*(1-keep);} if(violet) c=Violet(c); return c;});}
  static float[] Violet(float[] c){ float d=c[2]-c[0]; if(d>0.02f){ float r=c[0]+d*.75f, g=c[1]-Math.Max(0,(c[1]-c[0]))*.75f; c[0]=r;c[1]=g;} return c;}
  // Same thing with the lights out.
  public static Img Dark(Img k){return k.Map((x,y,c)=>{ float l=(c[0]+c[1]+c[2])/3,b=Cold(c),w=Math.Max(SS(.04f,.25f,c[0]-c[2]),c[0]>=c[2]?SS(.5f,.7f,l):0); for(int i=0;i<3;i++){ c[i]=c[i]*(1-w)+w*Math.Min(l,.5f)*.3f; c[i]*=1-.55f*b; } return c;});}
  public static Img ToViolet(Img k){return k.Map((x,y,c)=>Violet(c));}
  // Only what shines: windows and crystals.
  public static Img Glow(Img k){return k.Map((x,y,c)=>{float g=Math.Max(Math.Max(Warm(c),Cold(c)),SS(.68f,.8f,(c[0]+c[1]+c[2])/3)); c[3]*=g; return c;});}
}
'@
$d="$env:USERPROFILE\Downloads"; $g=(Resolve-Path "$PSScriptRoot\..\..\graphics").Path
New-Item -ItemType Directory -Force "$g\icons","$g\technology","$g\entity" | Out-Null
# planet
$p=[Img]::Load("$d\lumos1.jpeg").Key($false); "planet box $($p.Box())"
$big=[Art]::Planet($p,0.5); $big.Resize(124,124,776,776,512,512).Save("$g\icons\starmap-planet-lumos.png")
$big.Resize(110,110,804,804,256,256).Save("$g\technology\lumos.png")
[Art]::Planet($p,1.6).Resize(130,130,764,764,64,64).Sharpen(0.5).Save("$g\icons\lumos.png")
# science pack
$s=[Img]::Load("$d\lumos_sci1.jpeg").Key($true); "flask box $($s.Box())"
[Art]::Lifted($s,0.8,1.12).Resize(82,82,860,860,64,64).Sharpen(0.6).Save("$g\icons\lumos-science-pack.png")
# doorway
$i=[Img]::Load("$d\lumos_crackicon.jpeg").Key($false); "door box $($i.Box())"
$l=[Art]::Lifted($i,0.75,1.12); $v=[Art]::ToViolet($l)
$l.Resize(102,110,820,820,64,64).Sharpen(0.5).Save("$g\icons\microverse-entrance.png")
$v.Resize(102,110,820,820,64,64).Sharpen(0.5).Save("$g\icons\nanoverse-entrance.png")
$l.Resize(82,90,860,860,128,128).Sharpen(0.3).Save("$g\icons\lumos-item-group.png")
$l.Resize(82,90,860,860,256,256).Save("$g\technology\smaller-hands.png")
# entrance in the world: 5 tiles wide, every pixel the original has
$c=[Img]::Load("$d\lumos_crack1.jpeg").Key($false); "crack box $($c.Box())"
foreach($n in 'microverse','nanoverse'){ $e=[Art]::Ground($c,($n -eq 'nanoverse')).Resize(64,256,896,560,896,560); $e.Save("$g\entity\$n-entrance.png"); $w=[Art]::Glow([Art]::Ground($c,$false).Resize(64,256,896,560,896,560)); if($n -eq "nanoverse"){$w=[Art]::ToViolet($w)}; $w.Save("$g\entity\$n-entrance-glow.png") }
# exit, the same place seen from inside: 5 by 5 tiles. Broken is the same door with the lights out.
function door($img){,$img.Resize(102,110,820,820,640,640)}
(door $l).Save("$g\entity\microverse-exit.png"); (door $v).Save("$g\entity\nanoverse-exit.png")
(door ([Art]::Glow($l))).Save("$g\entity\microverse-exit-glow.png"); (door ([Art]::ToViolet([Art]::Glow($l)))).Save("$g\entity\nanoverse-exit-glow.png")
$k=[Art]::Dark($l); (door $k).Save("$g\entity\microverse-exit-broken.png")
$k.Resize(102,110,820,820,64,64).Sharpen(0.5).Save("$g\icons\microverse-exit-broken.png")
# contact sheet
Add-Type -AssemblyName System.Drawing
$b=New-Object Drawing.Bitmap 1280,700; $q=[Drawing.Graphics]::FromImage($b); $q.Clear([Drawing.Color]::FromArgb(49,48,49)); $q.InterpolationMode='NearestNeighbor'; $q.PixelOffsetMode='Half'
function put($f,$x,$y,$z){$m=[Drawing.Image]::FromFile("$g\$f"); $q.DrawImage($m,$x,$y,[int]($m.Width*$z),[int]($m.Height*$z)); $m.Dispose()}
$x=5; foreach($f in 'lumos','lumos-science-pack','microverse-entrance','nanoverse-entrance'){put "icons\$f.png" $x 5 3; put "icons\$f.png" ($x+60) 200 1; put "icons\$f.png" ($x+140) 215 0.5; $x+=200}
put 'icons\lumos-item-group.png' 820 5 1; put 'technology\lumos.png' 970 5 1; put 'technology\smaller-hands.png' 970 270 1; put 'icons\starmap-planet-lumos.png' 5 280 0.8
$q.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(44,40,38))),430,280,520,415); put 'entity\microverse-entrance.png' 440 285 0.3; put 'entity\nanoverse-entrance.png' 440 490 0.3; put 'entity\microverse-exit.png' 710 285 0.3; put 'entity\microverse-exit-broken.png' 710 490 0.3; put 'entity\nanoverse-exit.png' 1000 490 0.3
$q.Dispose(); $b.Save("$env:TEMP\lumos-art-sheet.png"); $b.Dispose()
