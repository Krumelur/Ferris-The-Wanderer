unit Sprites;

interface

var YTable : Word;

procedure LoadSprite(FileName : String; Num : Word; Offset : LongInt; var P : Pointer);
procedure DisposeSprite(var P : Pointer);
procedure PutSprite(Segm : Pointer; X, Y : Word);
procedure LoadPalette(FileName : String; var P : Word);
procedure MoveModeOn;
procedure MoveModeOff;

implementation

function MemAlloc(Size : Word) : Word; assembler;
asm
         mov       ah, 48h
         mov       bx, Size
         add       bx, 15
         shr       bx, 4
         int       21h
end;

function DeAlloc(Segm : Word) : Boolean; assembler;
asm
         mov       ax, Segm
         mov       es, ax
         mov       ah, 49h
         int       21h
         rcl       al, 1
end;

var i : Word;

procedure LoadSprite(FileName : String; Num : Word; Offset : LongInt; var P : Pointer);
var f              : file;
    Desc           : String[8];
    Count, i, Size : Word;
    Offs           : LongInt;
    Segm           : Word;
begin
  Dec(Num);
  Assign(f, FileName);
  {$I-} Reset(f, 1); {$I+}
  if IOResult <> 0 then begin
    asm
      mov ax, 03h
      int     10h
    end;
    Write(#7);
    WriteLn('File "', FileName, '" is missing!!!');
    WriteLn;
    WriteLn('Press any key to reboot...');
    repeat until Port[$60] < $80;
    MemW[$0040:$0072] := $1234;
    if Mem[$F000:$FEEE] = $FC then
      Inline($B0/$FE/$BA/$64/$00/$EE/$FE);
    Inline($EA/$00/$00/$FF/$FF);
  end;
  Seek(f, Offset);
  Mem[Seg(Desc):Ofs(Desc)] := 8;
  BlockRead(f, Mem[Seg(Desc):Ofs(Desc)+1], 8);
  BlockRead(f, Count, 2);
  Offs := Count shl 1+10+Offset;
  for i := 0 to Num do begin
    BlockRead(f, Size, 2);
    Offs := Offs+Size;
  end;
  Offs := Offs-Size;
  Seek(f, Offs);
  Segm := MemAlloc(Size);
  BlockRead(f, Mem[Segm:0], Size);
  P := Ptr(Segm, 0);
  Close(f);
end;

procedure DisposeSprite(var P : Pointer);
begin
  DeAlloc(Seg(P));
end;

procedure PutSprite(Segm : Pointer; X, Y : Word); assembler;
asm
   push  ds
   mov   si, Y
   shl   si, 1
   mov   ax, YTable
   mov   ds, ax
   lodsw
   mov   cx, X
   shr   X, 2
   add   ax, X
   mov   di, ax
   and   cx, 3
   mov   ah, 1
   shl   ah, cl
   call  Segm
   pop   ds
end;

procedure LoadPalette(FileName : String; var P : Word);
var f : file;
begin
  P := MemAlloc(768);
  Assign(f, FileName);
  Reset(f, 1);
  BlockRead(f, Mem[P:0], 768);
  Close(f);
end;

procedure MoveModeOn; assembler;
asm
         mov       dx, 3CEh
         mov       ax, 4105h
         out       dx, ax
         mov       dx, 3C4h
         mov       ax, 0F02h
         out       dx, ax
end;

procedure MoveModeOff; assembler;
asm
         mov       dx, 3CEh
         mov       ax, 4005h
         out       dx, ax
end;

begin
  YTable := MemAlloc(450*2);
  for i := 0 to 449 do MemW[YTable:i shl 1] := i*84;
end.