unit NewCrash;

interface

procedure InitCrash(Num : Word);
procedure DisposeCrash;
procedure SetCrashXYWH(X, W, Y, H : Word; Num : Word);
procedure SetupCrashAlive(Num : Word; Alive : Byte);
function  GetCrash(Num : Word) : Word;
function  TestCrash(Num, X, W, Y, H : Word) : Boolean;
procedure WriteTmp(Num : Word);

implementation

uses VAS;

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

var CrashBuf : Word;
    MaxNum   : Word;

procedure InitCrash(Num : Word);
var i : Word;
begin
  if Num > 200 then Num := 200;
  MaxNum := Num;
  for i := 0 to Num do MemW[CrashBuf:i shl 4+8] := 1;
end;

procedure DisposeCrash;
begin
  DeAlloc(CrashBuf);
end;

procedure SetCrashXYWH(X, W, Y, H : Word; Num : Word); assembler;
asm
         mov       ax, Num
         shl       ax, 4
         mov       di, ax
         mov       ax, CrashBuf
         mov       es, ax
         mov       ax, X
         stosw
         mov       ax, W
         add       ax, X
         stosw
         mov       ax, Y
         stosw
         mov       ax, H
         add       ax, Y
         stosw
end;

procedure SetupCrashAlive(Num : Word; Alive : Byte); assembler;
asm
         mov       di, Num
         shl       di, 4
         add       di, 8
         mov       ax, CrashBuf
         mov       es, ax
         mov       al, Alive
         stosb
end;

function GetCrash(Num : Word) : Word; assembler;
var NumX, NumY,
    NumXW, NumYH,

    XInfo, YInfo,
    XWInfo, YHInfo,
    AliveInfo      : Word;
asm
         cld
         push      ds
         mov       cx, MaxNum
         mov       si, Num
         shl       si, 4
         mov       ax, CrashBuf
         mov       ds, ax
         lodsw
         mov       NumX, ax
         lodsw
         mov       NumXW, ax
         lodsw
         mov       NumY, ax
         lodsw
         mov       NumYH, ax
         xor       si, si
         xor       bx, bx
  @@Loop:
         cmp       bx, Num
         jne       @@NotEqualNum
         add       si, 16
         jmp       @@NoCheck
  @@NotEqualNum:
         lodsw
         mov       XInfo, ax
         lodsw
         mov       XWInfo, ax
         lodsw
         mov       YInfo, ax
         lodsw
         mov       YHInfo, ax
         lodsw
         add       si, 6
         and       al, al
         jz        @@NoCheck      { Monster is killed }
         mov       ax, XInfo
         cmp       NumX, ax
         jb        @@0            { Wenn NumX >= XInfo dann checken... }
         mov       ax, XWInfo
         cmp       NumX, ax
         ja        @@NoCheck      { NumX > XWInfo ==> keine Kollision }
         mov       ax, YInfo      {   ansonsten: X-Koord. Åberschneiden sich }
         cmp       NumY, ax       { Vergleich Y-Koord: }
         jb        @@1
         mov       ax, YHInfo
         cmp       NumY, ax
         ja        @@NoCheck
         mov       ax, bx
         jmp       @@Crashed
  @@1:
         cmp       NumYH, ax
         jb        @@NoCheck
         mov       ax, bx
         jmp       @@Crashed
  @@0:
         cmp       NumXW, ax
         jb        @@NoCheck      { NumXW < XInfo ==> keine Kollision }
         mov       ax, YInfo
         cmp       NumY, ax
         jb        @@2
         mov       ax, YHInfo
         cmp       NumY, ax
         ja        @@NoCheck
         mov       ax, bx
         jmp       @@Crashed
  @@2:
         cmp       NumYH, ax
         jb        @@NoCheck
         mov       ax, bx
         jmp       @@Crashed
  @@NoCheck:
         inc       bx
         loop      @@Loop
         mov       ax, $FFFF
  @@Crashed:
         pop       ds
end;

function TestCrash(Num, X, W, Y, H : Word) : Boolean; assembler;
var NumX, NumY,
    NumXW, NumYH : Word;
asm
         cld
         mov       ax, X
         add       W, ax
         mov       ax, Y
         add       H, ax
         push      ds
         mov       si, Num
         shl       si, 4
         mov       ax, CrashBuf
         mov       ds, ax
         lodsw
         mov       NumX, ax
         lodsw
         mov       NumXW, ax
         lodsw
         mov       NumY, ax
         lodsw
         mov       NumYH, ax

         mov       ax, X
         cmp       NumX, ax
         jb        @@0
         mov       ax, W
         cmp       NumX, ax
         ja        @@NoCheck
         mov       ax, Y
         cmp       NumY, ax
         jb        @@1
         mov       ax, H
         cmp       NumY, ax
         ja        @@NoCheck
         mov       ax, 1
         jmp       @@Crashed
  @@1:
         cmp       NumYH, ax
         jb        @@NoCheck
         mov       ax, 1
         jmp       @@Crashed
  @@0:
         cmp       NumXW, ax
         jb        @@NoCheck
         mov       ax, Y
         cmp       NumY, ax
         jb        @@2
         mov       ax, H
         cmp       NumY, ax
         ja        @@NoCheck
         mov       ax, 1
         jmp       @@Crashed
  @@2:
         cmp       NumYH, ax
         jb        @@NoCheck
         mov       ax, 1
         jmp       @@Crashed
  @@NoCheck:
         xor       ax, ax
  @@Crashed:
         pop       ds
end;

procedure WriteTmp(Num : Word);
var St : String;
begin
  Str(MemW[CrashBuf:Num shl 4], St);
  WriteNText(30, 50, 15, 0, St);
  WriteNText(30, 250, 15, 0, St);
  Str(MemW[CrashBuf:Num shl 4+2], St);
  WriteNText(30, 60, 15, 0, St);
  WriteNText(30, 260, 15, 0, St);
  Str(MemW[CrashBuf:Num shl 4+4], St);
  WriteNText(30, 70, 15, 0, St);
  WriteNText(30, 270, 15, 0, St);
  Str(MemW[CrashBuf:Num shl 4+6], St);
  WriteNText(30, 80, 15, 0, St);
  WriteNText(30, 280, 15, 0, St);
  Str(MemW[CrashBuf:Num shl 4+8], St);
  WriteNText(30, 90, 15, 0, St);
  WriteNText(30, 290, 15, 0, St);
{  repeat until Port[$60] = $02;}
end;

{function TestCrash(Num, X, W, Y, H : Word) : Boolean;
begin
  Inc(MaxNum);
  SetCrashXYWH(X, W, Y, H, MaxNum);
  TestCrash := GetCrash(Num) = MaxNum;
  Dec(MaxNum)
end;}

begin
  CrashBuf := MemAlloc(201 shl 4);
end.