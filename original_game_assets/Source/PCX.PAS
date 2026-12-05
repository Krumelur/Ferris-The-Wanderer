{$Q-}
uses VAS;

procedure Pixel(x, addr : Word; Col : Byte); assembler;
asm
        mov dx,3C4h
        mov al,2
        mov cx,x
        and cl,3
        mov ah,1
        shl ah,cl
        out dx,ax
        mov ax,0A000h
        mov es,ax
        mov di,addr
        mov ax,x
        shr ax,2
        add di,ax
        mov al,Col
        stosb
end;

procedure ShowPCX(f : String; x, y : Word);
const
  BufSize = 32000;
var
  q : file;
  Buf : Pointer;
  anz, pos, c, w, h, e, pack, yaddr : Word;
begin
  GetMem(Buf,BufSize);
  Assign(q,f);
  Reset(q,1);
  BlockRead(q,Buf^,128,anz);
  if (Mem[Seg(Buf^):Ofs(Buf^)  ] <> 10) or
     (Mem[Seg(Buf^):Ofs(Buf^)+3] <> 8) then
    begin
      Close(q);
      Exit;
    end;
  w := Succ((Mem[Seg(Buf^):Ofs(Buf^)+ 9]-Mem[Seg(Buf^):Ofs(Buf^)+ 5])*256+
            Mem[Seg(Buf^):Ofs(Buf^)+ 8]-Mem[Seg(Buf^):Ofs(Buf^)+ 4]);
  h := Succ((Mem[Seg(Buf^):Ofs(Buf^)+11]-Mem[Seg(Buf^):Ofs(Buf^)+ 7])*256+
            Mem[Seg(Buf^):Ofs(Buf^)+10]-Mem[Seg(Buf^):Ofs(Buf^)+ 6]);
  pack := 0;
  c := 0;
  e := y+h;
  yaddr := y*80;
  repeat
    BlockRead(q,Buf^,BufSize,anz);
    pos := 0;
    while (pos < anz) and (y < e) do
      begin
        if pack <> 0 then begin
          HorizLine(x+c,y,pack,Mem[Seg(Buf^):Ofs(Buf^)+pos]);
          c := c+pack;
          pack := 0;
        end else if (Mem[Seg(Buf^):Ofs(Buf^)+pos] and $C0) = $C0 then
          pack := Mem[Seg(Buf^):Ofs(Buf^)+pos] and $3F
          else begin
            Pixel(x+c,yaddr,Mem[Seg(Buf^):Ofs(Buf^)+pos]);
            Inc(c);
          end;
        Inc(pos);
        if c = w then begin
          c := 0;
          Inc(y);
          YAddr := YAddr+80);
        end;
      end;
  until (anz = 0) or (y >= e);
  Seek(q,FileSize(q)-3*256-1);
  BlockRead(q,Buf^,3*256+1);
  if Mem[Seg(Buf^):Ofs(Buf^)] = 12 then begin
    for x := 1 to 3*256 do
      Mem[Seg(Buf^):Ofs(Buf^)+x] := Mem[Seg(Buf^):Ofs(Buf^)+x] shr 2;
{    SetVGAPal(Ptr(Seg(Buf^),Ofs(Buf^)+1),0,256);}
  end;
  Close(q);
end;

begin
  InitNGraph(N320x200,80);
  ShowPCX('TITLE.PIC',0,0);
  ReadLn;
end.