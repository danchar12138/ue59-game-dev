using System;
using System.IO;
namespace UE59 {
 public sealed class CueAudio {
  public readonly int Rate,Channels,Frames;
  public readonly double Seconds;
  readonly short[] data;
  public CueAudio(string file) {
   using(var r=new BinaryReader(File.OpenRead(file))) {
    if(r.ReadUInt32()!=0x46464952 || r.ReadUInt32()!=r.BaseStream.Length-8 || r.ReadUInt32()!=0x45564157)throw new InvalidDataException("Expected PCM WAV");
    while(r.BaseStream.Position<r.BaseStream.Length){
     uint id=r.ReadUInt32();int len=r.ReadInt32();long end=r.BaseStream.Position+len;
     if(len<0 || end>r.BaseStream.Length)throw new InvalidDataException("Truncated WAV");
     if(id==0x20746d66){
      if(len<16 || Rate!=0 || r.ReadInt16()!=1)throw new InvalidDataException("Expected PCM format");
      Channels=r.ReadInt16();Rate=r.ReadInt32();r.ReadInt32();
      if(Channels<1 || Channels>2 || Rate<8000 || Rate>96000 || r.ReadInt16()!=2*Channels || r.ReadInt16()!=16)throw new InvalidDataException("Expected mono/stereo signed 16-bit PCM");
     } else if(id==0x61746164){
      if(Rate==0 || data!=null || len<=0 || len>128*1024*1024 || len%(2*Channels)!=0)throw new InvalidDataException("Invalid or oversized PCM data");
      Frames=len/(2*Channels);Seconds=(double)Frames/Rate;
      data=new short[len/2];Buffer.BlockCopy(r.ReadBytes(len),0,data,0,len);
     }
     r.BaseStream.Position=end+(len%2);
    }
    if(data==null)throw new InvalidDataException("Missing samples");
   }
  }
  double At(int i){return Channels==1?data[i]:(data[2*i]+data[2*i+1])*.5;}
  public double[] Match(CueAudio cue,double time,int window,int probe){
   if(cue.Rate!=Rate || !(time>=0 && time<Seconds))throw new ArgumentException("Check rate and cue time");
   int stride=Math.Max(1,Rate/12000),n=Math.Min(cue.Frames,probe*Rate/1000)/stride;
   if(n*stride<Rate/40)throw new ArgumentException("Cue too short");
   int start=Math.Max(0,(int)Math.Round(Rate*time)-window*Rate/1000),end=Math.Min(Frames-n*stride,(int)Math.Round(Rate*time)+window*Rate/1000);
   double[] a=new double[n];double sum=0,aa=0;
   for(int i=0;i<n;i++){a[i]=cue.At(i*stride);sum+=a[i];}
   for(int i=0;i<n;i++){a[i]-=sum/n;aa+=a[i]*a[i];}
   if(aa<=0)throw new ArgumentException("Silent reference");
   double best=0,gain=0;int peak=-1;
   for(int k=start;k<=end;k++){
    double xy=0,yy=0,y=0;
    for(int i=0,j=k;i<n;i++,j+=stride){double s=At(j);xy+=a[i]*s;yy+=s*s;y+=s;}
    yy-=y*y/n;
    if(yy<=0)continue;
    double c=xy/Math.Sqrt(aa*yy);
    if(c>best){peak=k;best=c;gain=xy/aa;}
   }
   return new double[]{(double)peak/Rate,best,gain};
  }
 }
}
