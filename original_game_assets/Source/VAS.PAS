unit VAS;

{$R-}

interface

type
  VASType = object
    SpriteCount, ClipX, ClipY, ClipW, ClipH, Error : Word;
    Clip : Boolean;
    SprPtr : Pointer;
    constructor InitVAS;
    procedure LoadSprites(Path : String; Start, Count : Word);
    procedure SetClip(X, Y, W, H : Word);
    procedure PutSprite(SpriteX, SpriteY : Integer; Handle, Mode : Word);
    procedure ToggleSprite(SpriteX, SpriteY, Handle, Mode : Word);
    procedure FlipSpriteX(Handle : Word);
    procedure FlipSpriteY(Handle : Word);
    procedure AllocSprite(Handle, Width, Height : Word);
    procedure SetSpriteAddr(Handle, Width, Height : Word; Addr : Pointer);
    function GetSpriteAddr(Handle : Word) : Pointer;
    function GetMaxHandle : Word;
    function GetSpriteHeight(Handle : Word) : Word;
    function GetSpriteWidth(Handle : Word) : Word;
    destructor DisposeAllSprites;
  end;
(*  BkgrType = object
    Width, Height, Error : Word;
    BkgrPtr : Pointer;
    constructor InitBkgr(W, H : Word);
    procedure SaveBkgr(X, Y : Word);
    procedure RestoreBkgr(X, Y : Word);
    destructor DisposeBkgr;
  end;*)
  VASPtr  = ^VASType;
(*  BkgrPtr = ^BkgrType;*)

const
  GMode : Byte = $FF;
  ScrWidth : Word = $FFFF;
  ScrSeg : Word = $A000;
  ScrX : Word = 0;
  ScrY : Word = 0;
  On              = 1;
  Off             = 0;
  VASNoError      = 0;
  VASOutOfMemory  = 1;
  VASNoHandle     = 2;
  VASNoSpriteFile = 4;
  VASFileNotFound = 5;
  N320x200        = 0;
  N320x400        = 1;
  N360x200        = 2;
  N360x350        = 3;
  N360x480        = 4;
  NormalPut       = 0;
  AndPut          = 1;
  OrPut           = 2;
  XorPut          = 3;
  Lines : array[0..4] of Word = (200, 400, 200, 350, 480);
  MouseCur : Boolean = False;
  MCursor : array[0..143] of Byte =
    ( 255, 255, 255, 000, 255, 255, 000, 255, 255, 000, 255, 255,
      000, 000, 255, 000, 254, 255, 000, 254, 255, 000, 254, 255,
      000, 254, 000, 000, 254, 254, 000, 000, 000, 255, 000, 255,
      255, 255, 255, 000, 255, 255, 254, 255, 255, 254, 255, 255,
      254, 255, 255, 254, 000, 255, 254, 254, 255, 254, 254, 255,
      254, 254, 255, 254, 254, 000, 000, 254, 000, 255, 000, 255,
      255, 255, 255, 255, 255, 255, 000, 255, 255, 254, 255, 255,
      254, 255, 255, 254, 255, 255, 254, 000, 255, 254, 254, 255,
      254, 254, 255, 254, 000, 255, 000, 254, 255, 255, 000, 255,
      255, 255, 255, 255, 255, 255, 255, 255, 255, 000, 255, 255,
      254, 255, 255, 254, 255, 255, 254, 255, 255, 254, 000, 255,
      254, 254, 255, 000, 254, 255, 000, 000, 255, 255, 000, 255 );
var
  CRTC, MouseX, MouseY : Word;
  MC : VASPtr;

procedure Set50Hz;
procedure ErrorReport(St : String);
function  MemAlloc(Size : Word) : Word;
function  DeAlloc(Segm : Word) : Boolean;
procedure LoadMem(Path : String; P : Pointer; Start : Longint; Count : Word);
function  GetX : Word;
function  GetY : Word;
function  GetKeys : Word;
procedure SetMouseXY(X, Y : Word);
procedure MouseWin(X1, Y1, X2, Y2 : Word);
function  MouseEvent(SX, SY, Width, Height : Word; Button1, Button2 : Byte) : Boolean;
procedure MouseCurOn;
procedure MouseCurOff;
procedure SetMouseCur(CAddr : Pointer; Width, Height : Byte);
procedure DeInstallMouse;
procedure XMove(SourceX, SourceY, DestX, DestY, Width, Height : Word);
procedure ClearNScreen;
procedure SetOffset(Width: Word);
procedure WaitVRetrace;
procedure SetScrPos(X, Y : Word);
procedure SetDoubleScan(i : Word);
procedure InitNGraph(Mode, ScrW : Word);
procedure SetSplit(ScanLine : Word);
procedure PelPanSplit;
procedure Screen(OnOff : Byte);
procedure SetVGAPal(Tab, O : Word; Start : Byte; Count : Word);
procedure GetVGAPal(Tab, O : Word; Start : Byte; Count : Word);
{procedure SetVGAPal(Tab : Pointer; Start : Byte; Count : Word);
procedure GetVGAPal(Tab : Pointer; Start : Byte; Count : Word);}
procedure SetPutMode(Mode, Rotate : Byte);
procedure SetPixel(X, Y : Word; C : Byte);
function  GetPixel(X, Y : Word) : Byte;
procedure HorizLine(X, Y, L : Word; C : Byte);
procedure VertLine(X, Y, L : Word; C : Byte);
procedure DrawLine(x1, y1, x2, y2 : integer; c : byte);
procedure Rect(X, Y, W, H : Word; C : Byte);
procedure Stripe(X, Y, W, H : Word; C : Byte);
procedure XBar(X, Y, W, H : Word; C : Byte);
procedure WriteNText(x, y : Word; fc, bc : Byte; St : String);
procedure ShowPCX(f : String; x, y, n : Word; StartOfs : LongInt);
{procedure XShowPCX(f : String; x, y : Word; Loc : LongInt);}
procedure StandardVideoMode(Num : Word);

implementation

{
------------------------------------------------------------------------------
}

uses Dos, Crt;

procedure PutLayer(X, Y, Width, Height, SSeg, SOfs, ScrWidth, Border, Layer, Mode : Word); external;
{$L VAS001.OBJ}
procedure GetSprite(X, Y, Width, Height, DestSeg, DestOfs, ScrWidth : Word); external;
{$L VAS002.OBJ}
procedure PutSpr(X, Y, Width, Height, SpriteSeg, SpriteOfs, ScrWidth, Mode : Word); external;
{$L VAS004.OBJ}
procedure Toggle(X, Y, Width, Height, SpriteSeg, SpriteOfs, ScrWidth, Mode : Word); external;
{$L VAS005.OBJ}
procedure AssHand; external;
{$L MOUSEEV.OBJ}

procedure Set50Hz;
begin
  Port[$3D4] := $11;
  Port[$3D5] := Port[$3D5] and $7F;
  Port[$3D4] := 6;
  Port[$3D5] := $40;
  Port[$3D4] := 7;
  Port[$3D5] := Port[$3D5] and not $1;
  Port[$3D5] := Port[$3D5] or $20;
  Port[$3D4] := $10;
  Port[$3D5] := $E0;
end;

procedure ErrorReport(St : String);
begin
  if GMode <> $FF then begin
    WriteNText(0,0,7,0,St);
  end else begin
    DirectVideo := False;
    Write(St);
    DirectVideo := True;
  end;
end;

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

procedure LoadMem(Path : String; P : Pointer; Start : Longint; Count : Word);
var
  f : file;
begin
  Assign(f, Path);
  Reset(f, 1);
  Seek(f, Start);
  BlockRead(f, P^, Count);
  Close(f);
end;

{
------------------------------------------------------------------------------
}

function  GetX : Word; assembler;
asm
    mov      ax, 03h
    int      33h
    mov      ax, cx
end;

function  GetY : Word; assembler;
asm
    mov      ax, 03h
    int      33h
    mov      ax, dx
end;

function  GetKeys : Word; assembler;
asm
    mov      ax, 05h
    int      33h
end;

procedure SetMouseXY(X, Y : Word); assembler;
asm
    mov      ax, 04h
    mov      cx, X
    mov      dx, Y
    int      33h
end;

procedure MouseWin(X1, Y1, X2, Y2 : Word); assembler;
asm
    mov      ax, 07h
    mov      cx, X1
    mov      dx, X2
    int      33h
    mov      ax, 08h
    mov      cx, Y1
    mov      dx, Y2
    int      33h
end;

function  MouseEvent(SX, SY, Width, Height : Word; Button1, Button2 : Byte) : Boolean;
var i    : Byte;
    x, y : Word;
begin
  i := GetKeys; x := GetX; y := GetY;
  MouseEvent := ((i = Button1) or (i = Button2)) and
                (x >= SX) and (x <= SX+Width-1) and
                (y >= SY) and (y <= SY+Height-1);
end;

procedure MouseEventHandler(Event, Keys, X, Y : Word);
begin
  if MouseCur and ((MouseX <> x) or (MouseY <> y)) then begin
    MC^.ToggleSprite(ScrX+MouseX, ScrY+MouseY, 0, 1);
    MouseX := x; MouseY := y;
    MC^.ToggleSprite(ScrX+MouseX, ScrY+MouseY, 0, 1);
  end;
end;

procedure MouseCurOn;
var
  x, y : Integer;
begin
  if MouseCur = False then begin
    asm
      mov      ax, 03h
      int      33h
      mov      MouseX, cx
      mov      MouseY, dx
    end;
    MC^.ToggleSprite(ScrX+MouseX, ScrY+MouseY, 0, 1);
    MouseCur := True;
  end;
end;

procedure MouseCurOff;
begin
  if MouseCur = True then begin
    MouseCur := False;
    MC^.ToggleSprite(ScrX+MouseX, ScrY+MouseY, 0, 1);
  end;
end;

procedure SetMouseCur(CAddr : Pointer; Width, Height : Byte);
begin
  MouseCurOff;
  MC^.SetSpriteAddr(0, Width, Height, CAddr);
  MouseCurOn;
end;

procedure DeInstallMouse;
begin
  Dispose(MC, DisposeAllSprites);
end;

{
------------------------------------------------------------------------------
}

procedure XMove(SourceX, SourceY, DestX, DestY, Width, Height : Word); assembler;
asm
    push     ds
    mov      dx, 3CEh
    mov      ax, 4105h
    out      dx, ax
    mov      ax, ScrWidth
    mul      SourceY
    add      ax, SourceX
    mov      si, ax
    mov      ax, ScrWidth
    mul      DestY
    add      ax, DestX
    mov      di, ax
    mov      bx, ScrWidth
    sub      bx, Width
    mov      cx, Height
    cld
    cmp      si, di
    je       @@2
    ja       @@0
    std
    mov      ax, ScrWidth
    mul      cx
    sub      ax, bx
    dec      ax
    add      si, ax
    add      di, ax
    neg      bx
  @@0:
    mov      ax, ScrSeg
    mov      ds, ax
    mov      es, ax
    mov      dx, 3C4h
    mov      ax, 0F02h
    out      dx, ax
  @@1:
    push     cx
    mov      cx, Width
    rep      movsb
    add      si, bx
    add      di, bx
    pop      cx
    loop     @@1
  @@2:
    mov      dx, 3CEh
    mov      ax, 4005h
    out      dx, ax
    pop      ds
end;

procedure ClearNScreen; assembler;
asm
    mov      ax, 0A000h
    mov      es, ax
    xor      di, di
    mov      dx, 3C4h
    mov      ax, 0F02h
    out      dx, ax
    mov      cx, 0FFFFh
    xor      ax, ax
    rep      stosw
end;

procedure SetOffset(Width: Word);
begin
  Port[CRTC] := $13;
  Port[CRTC+1] := Width div 2;
  ScrWidth := Width;
  MemW[$0000:$044A] := Width;
end;

procedure WaitVRetrace; assembler;
asm
    mov      dx, CRTC
    add      dx, 6
  @@1:
    in       al, dx
    test     al, 8
    jne      @@1
  @@2:
    in       al, dx
    test     al, 8
    je       @@2
end;

procedure SetScrPos(x, y : Word);
var
  Addr : Word;
  MOO : Boolean;
begin
{  Inline($FA);}
  Addr := ScrWidth * y + x shr 2;
{  MOO := MouseCur;
  if MOO then MouseCurOff;}
  Port[CRTC] := $0C;
  Port[CRTC+1] := Hi(Addr);
  Port[CRTC] := $0D;
  Port[CRTC+1] := Lo(Addr);
  WaitVRetrace;
  asm
    mov      dx, 3dah
    in       al, dx
    mov      dx, 3c0h
    mov      al, 13h
    out      dx, al
    mov      ax, x
    and      al, 3
    shl      al, 1
    out      dx, al
    mov      al, 32
    out      dx, al
  end;
  ScrX := x; ScrY := y;
{  if MOO then MouseCurOn;}
{  Inline($FB);}
end;

procedure SetDoubleScan(i : Word);
var p : Byte;
begin
  Port[$03d4] := 9;
  p := Portw[$03d5] and $40+i and 31;
  Port[$03d5] := p;
end;

procedure InitNGraph(Mode, ScrW : Word);
const
  CRTC : array[2..4,0..23] of Byte =
    (($6D,$59,$5A,$90,$60,$8B,$BF,$1F,
      $00,$41,$00,$00,$00,$00,$00,$00,
      $9C,$AE,$8F,$2D,$00,$96,$B9,$C3),
     ($6D,$59,$5A,$90,$60,$8B,$BF,$1F,
      $00,$40,$00,$00,$00,$00,$00,$00,
      $83,$A5,$5D,$2D,$00,$63,$BA,$C3),
     ($6D,$59,$5A,$90,$60,$8B,$0B,$3E,
      $00,$40,$00,$00,$00,$00,$00,$00,
      $EA,$8C,$DF,$2D,$00,$E7,$04,$C3));
  Misc : array[2..4] of Byte =
    ($67, $87, $C7);
var
  i : Byte;
begin
  asm
    mov     ax, 13h
    int     10h
  end;
  if Mode <= 1 then begin
    Port[$3CE] := $05;
    Port[$3CF] := Port[$3CF] and $EF;
    Port[$3CE] := $06;
    Port[$3CF] := Port[$3CF] and $FD;
    Port[$3C4] := $04;
    Port[$3C5] := Port[$3C5] and $F7 or $04;
    if Mode = 1 then begin
      Port[$3D4] := $09;
      Port[$3D5] := Port[$3D5] and $70;
    end;
    Port[$3D4] := $14;
    Port[$3D5] := Port[$3D5] and $BF;
    Port[$3D4] := $17;
    Port[$3D5] := Port[$3D5] or  $40;
    SetOffset(ScrW);
  end else if Mode <= 4 then begin
    Port[$3C4] := 4;
    Port[$3C5] := Port[$3C5] AND NOT $08;
    Inline($FA);
    Port[$3C4] := 0;
    Port[$3C5] := 1;
    Port[$3C2] := Misc[Mode];
    Port[$3C5] := 3;
    Inline($FB);
    Port[$3D4] := $11;
    Port[$3D5] := Port[$3D5] and $7F;
    for i := 0 to 23 do begin
      Port[$3D4] := i;
      Port[$3D5] := CRTC[Mode, i];
    end;
    SetOffset(ScrW);
  end;
  ClearNScreen;
  GMode := Mode;
  MouseWin(0,0,ScrWidth shl 2, Lines[GMode]);
end;

procedure SetSplit(ScanLine : Word);
begin
  Port[CRTC] := $18;
  Port[CRTC+1] := Lo(Scanline);
  Port[CRTC] := $07;
  if (ScanLine and $100) > 0 then Port[CRTC+1] := Port[CRTC+1] or $10
    else Port[CRTC+1] := Port[CRTC+1] and not $10;
  Port[CRTC] := $09;
  if (ScanLine and $200) > 0 then Port[CRTC+1] := Port[CRTC+1] or $40
    else Port[CRTC+1] := Port[CRTC+1] and not $40;
end;

{procedure PelPanSplit; assembler;
asm
   push     ds
   call     WaitVRetrace;
   mov      dx, 3ch
   mov      ax, 10h
   out      dx, ax
   mov      dx, 3c1h
   in       ax, dx
   or       ax, 20h
   mov      dx, 3ch
   out      dx, ax
   mov      ax, 20h
   out      dx, ax
   pop      ds
end;}

procedure PelPanSplit;
begin
  WaitVRetrace;
  Port[$3C0] := $10;
  Port[$3C0] := Port[$3C1] OR $20;
  Port[$3C0] := $20;
end;

procedure Screen(OnOff : Byte); assembler;
asm
    mov     ah, 12h
    cmp     OnOff, 0
    je      @@1
    mov     al, 0h
    mov     bl, 36h
    int     10h
    jmp     @@2
   @@1:
    mov     al, 01h
    mov     bl, 36h
    int     10h
   @@2:
end;

procedure SetVGAPal(Tab, O : Word; Start : Byte; Count : Word); assembler;
asm
    push     ds
    cld
    mov      ax, Tab
    mov      ds, ax
    mov      si, O
    mov      dx, 3C8h
    mov      al, Start
    out      dx, al
    mov      dx, 3C9h
    mov      cx, Count
  @@1:
    outsb
    outsb
    outsb
    loop     @@1
    pop      ds
end;

procedure GetVGAPal(Tab, O : Word; Start : Byte; Count : Word); assembler;
asm
    cld
    mov      ax, Tab
    mov      es, ax
    mov      di, O
    mov      dx, 3C7h
    mov      al, Start
    out      dx, al
    mov      dx, 3C9h
    mov      cx, Count
  @@1:
    insb
    insb
    insb
    loop     @@1
end;

procedure SetPutMode(Mode, Rotate : Byte);
begin
  Port[$3CE] := $03;
  Port[$3CF] := Rotate or (Mode shl 3);
end;

procedure SetPixel(X, Y : Word; C : Byte); assembler;
asm
    mov      dx, 3C4h
    mov      al, 2
    mov      cx, X
    and      cl, 3
    mov      ah, 1
    shl      ah, cl
    out      dx, ax
    mov      ax, 0A000h
    mov      es, ax
    mov      ax, ScrWidth
    mul      Y
    shr      X, 1
    shr      X, 1
    add      ax, X
    mov      di, ax
    mov      al, es:[di]
    mov      al, C
    mov      es:[di], al
end;

function  GetPixel(X, Y : Word) : Byte; assembler;
asm
    mov      dx, 3CEh
    mov      ax, X
    and      al, 3
    mov      ah, al
    mov      al, 4
    out      dx, ax
    mov      ax, 0A000h
    mov      es, ax
    mov      ax, ScrWidth
    mul      Y
    shr      X, 1
    shr      X, 1
    add      ax, X
    mov      di, ax
    mov      al, es:[di]
end;

procedure HorizLine(X, Y, L : Word; C : Byte); assembler;
asm
    cld
    mov      ax, 0A000h
    mov      es, ax
    mov      ax, ScrWidth
    mul      Y
    mov      bx, X
    shr      bx, 2
    add      ax, bx
    mov      di, ax
    push     di
    mov      dx, 3C4h
    mov      al, 02
    mov      cx, X
    and      cl, 3
    mov      ah, 1
    shl      ah, cl
    out      dx, ax
    inc      dx
    xor      bl, bl
@@1:
    pop      di
    push     di
    mov      cx, L
    mov      bh, cl
    shr      cx, 2
    and      bh, 3
    cmp      bh, bl
    jbe      @@2
    inc      cx
@@2:
    mov      al, C
    cmp      cx, 0
    je       @@4
@@3:
    mov      bh, es:[di]
    stosb
    loop     @@3
@@4:
    shl      ah, 1
    cmp      ah, 8
    jbe      @@5
    pop      di
    inc      di
    push     di
    mov      ah, 1
@@5:
    mov      al, ah
    out      dx, al
    inc      bl
    cmp      bl, 4
    jb       @@1
    pop      di
end;

procedure VertLine(X, Y, L : Word; C : Byte); assembler;
asm
    cld
    mov      ax, 0A000h
    mov      es, ax
    mov      ax, ScrWidth
    mul      Y
    mov      bx, X
    shr      bx, 2
    add      ax, bx
    mov      di, ax
    mov      dx, 3C4h
    mov      al, 02
    mov      cx, X
    and      cl, 3
    mov      ah, 1
    shl      ah, cl
    out      dx, ax
    mov      al, C
    mov      bx, ScrWidth
    dec      bx
    mov      cx, L
  @@1:
    mov      ah, es:[di]
    stosb
    add      di, bx
    loop     @@1
end;

procedure DrawLine(x1, y1, x2, y2 : Integer; c : Byte);

var
  d, dx, dy,
  aincr, bincr,
  xincr, yincr,
  x, y : Integer;

procedure SwapInt(var i1, i2: Integer);
var
  D : Integer;
begin
  D := i2;
  i2 := i1;
  i1 := D;
end;

begin
  if ( abs(x2-x1) < abs(y2-y1) ) then begin                                           { ber die Y-Achse }
    if ( y1 > y2 ) then begin
      SwapInt(x1,x2);
      SwapInt(y1,y2);
    end;
    if ( x2 > x1 ) then xincr := 1 else xincr := -1;
    dy := y2 - y1; dx := abs( x2-x1 );
    d  := 2 * dx - dy;
    aincr := 2 * (dx - dy); bincr := 2 * dx;
    x := x1; y := y1;
    SetPixel(x,y,c);
    for y:=y1+1 to y2 do begin
      if ( d >= 0 ) then begin
        Inc(x,xincr);
        Inc(d,aincr);
      end else Inc( d, bincr );
      SetPixel(x,y,c);
    end;
  end else begin
    if ( x1 > x2 ) then begin
      SwapInt( x1, x2 );
      SwapInt( y1, y2 );
    end;
    if ( y2 > y1 ) then yincr := 1 else yincr := -1;
    dx := x2 - x1; dy := abs( y2-y1 );
    d  := 2 * dy - dx;
    aincr := 2 * (dy - dx); bincr := 2 * dy;
    x := x1; y := y1;
    SetPixel(x,y,c);
    for x:=x1+1 to x2 do begin
      if ( d >= 0 ) then begin
        Inc(y,yincr);
        Inc(d,aincr);
      end else Inc(d,bincr);
      SetPixel(x,y,c);
    end;
  end;
end;

procedure Rect(X, Y, W, H : Word; C : Byte);
begin
  HorizLine(X, Y    , W, C);
  HorizLine(X, Y+H-1, W, C);
  VertLine(X    , Y, H, C);
  VertLine(X+W-1, Y, H, C);
end;

procedure Stripe(X, Y, W, H : Word; C : Byte);
var
  i : Word;
begin
  for i := Y to Y+H-1 do
    HorizLine(X, i, W, C);
end;

procedure XBar(X, Y, W, H : Word; C : Byte); assembler;
asm
    cld
    mov      ax, 0A000h
    mov      es, ax
    mov      ax, ScrWidth
    mul      Y
    add      ax, X
    mov      di, ax
    mov      dx, 3C4h
    mov      ax, 0F02h
    out      dx, ax
    mov      bx, ScrWidth
    sub      bx, W
    mov      al, C
    mov      ah, al
    mov      cx, H
  @@1:
    push     cx
    mov      cx, W
  @@2:
    mov      ah, es:[di]
    stosb
    loop     @@2
    add      di, bx
    pop      cx
    loop     @@1
end;

procedure WriteNText(x, y : Word; fc, bc : Byte; St : String);
var
  Height : Word absolute $0000:$0485;
  FPtr : Pointer absolute $0000:$010C;
  CharRow : Byte;
  FSeg, FOfs, i, j, k : Word;
begin
  FSeg := Seg(FPtr^);
  for k := 0 to Length(St)-1 do begin
    FOfs := Ofs(FPtr^)+Height*Mem[Seg(St):Ofs(St)+k+1];
    for i := 0 to Height-1 do begin
      CharRow := Mem[FSeg:FOfs];
      for j := 0 to 7 do begin
        if (CharRow and $80) <> 0 then SetPixel(x+k*8+j,y+i,fc)
          else if bc < $FF then SetPixel(x+k*8+j,y+i,bc);
        CharRow := CharRow shl 1;
      end;
      Inc(FOfs);
    end;
  end;
end;

procedure ShowPCX(f : String; x, y, n : Word; StartOfs : LongInt);
var q                             : file;
    b                             : array[0..4096] of Byte;
    anz, pos, c, w, h, e, pack, i : Word;
    S                             : array[1..30] of LongInt;
    P                             : Word;
    SeekAt                        : LongInt;
    Max                           : Word;
begin
  Screen(0);
  SeekAt := StartOfs;
  Max := 0;
  if n > 0 then begin
    FillChar(S, SizeOf(S), 0);
    Assign(q, f);
    Reset(q, 1);
    Seek(q, StartOfs);
    BlockRead(q, Max, 2);
    for i := 1 to n do BlockRead(q, S[i], 4);
    for i := 1 to n do SeekAt := SeekAt+S[i];
    SeekAt := SeekAt+(Max*4)-S[n]+2;
    Close(q);
  end;
  Assign(q, f);
  Reset(q, 1);
  if n = 0 then S[1] := FileSize(q);
  Seek(q, SeekAt);
  BlockRead(q, b[0], 128, anz);
  if (b[0] <> 10) or (b[3] <> 8) then begin
    Close(q);
    Exit;
  end;
  w := Succ((b[ 9]-b[5])*256+b[ 8]-b[4]);
  h := Succ((b[11]-b[7])*256+b[10]-b[6]);
  P := MemAlloc(w shl 1);
  pack := 0;
  c := 0;
  e := y+h;
  repeat
    BlockRead(q, b, 4096, anz);
    pos := 0;
    while (pos < anz) and (y < e) do begin
      if pack <> 0 then begin
        for c := c to c+pack do Mem[P:c] := b[pos];
        pack := 0;
      end else if (b[pos] and $C0) = $C0 then pack := b[pos] and $3F
        else begin
          Mem[P:c] := b[pos];
          Inc(c);
        end;
      Inc(pos);
      if c = w then begin
        c := 0;
        for i := 0 to 3 do begin
          asm
            push     cx
            mov      dx, 3C4h
            mov      al, 2
            out      dx, al
            inc      dx
            mov      cx, x
            add      cx, i
            and      cx, 3
            mov      al, 1
            shl      al, cl
            out      dx, al
            push     ds
            mov      ax, 0A000h
            mov      es, ax
            mov      ax, 84
            mul      y
            mov      bx, x
            shr      bx, 2
            add      ax, bx
            mov      di, ax
            mov      ax, P
            mov      ds, ax
            mov      si, i
            mov      cx, w
            shr      cx, 2
          @@1:
            movsb
            add      si, 3
            loop     @@1
            pop      ds
          end;
        end;
        Inc(y);
      end;
    end;
  until (anz = 0) or (y = e);
  if n = 0 then Seek(q, S[1]-3*256-1)
    else Seek(q, SeekAt+S[n]-3*256-1);
  BlockRead(q, b, 3*256+1);
  if b[0] = 12 then begin
    for x := 1 to 3*256+1 do b[x] := b[x] shr 2;
    SetVGAPal(Seg(b[1]), Ofs(b[1]), 0, 256);
  end;
  DeAlloc(P);
  Close(q);
end;

(*
procedure XShowPCX(f : String; x, y : Word; Loc : LongInt);
var q                             : file;
    b                             : array[0..4096] of Byte;
    anz, pos, c, w, h, e, pack, i : Word;
    P                             : Pointer;
    SeekAt                        : LongInt;
begin
  Screen(0);
  SeekAt := Loc;
  Assign(q, f);
  Reset(q, 1);
  Seek(q, SeekAt);
  BlockRead(q, b[0], 128, anz);
  if (b[0] <> 10) or (b[3] <> 8) then begin
    Close(q);
    Exit;
  end;
  w := Succ((b[9]-b[5])*256+b[8]-b[4]);
  h := Succ((b[11]-b[7])*256+b[10]-b[6]);
  if MemAlloc(P, w) > 0 then Exit;
  pack := 0;
  c := 0;
  e := y+h;
  repeat
    BlockRead(q, b, 4096, anz);
    pos := 0;
    while (pos < anz) and (y < e) do begin
      if pack <> 0 then begin
        for c := c to c+pack do Mem[Seg(P^):Ofs(P^)+c] := b[pos];
        pack := 0;
      end else if (b[pos] and $C0) = $C0 then pack := b[pos] and $3F
        else begin
          Mem[Seg(P^):Ofs(P^)+c] := b[pos];
          Inc(c);
        end;
      Inc(pos);
      if c = w then begin
        c := 0;
        for i := 0 to 3 do begin
          Port[$3C4] := 2;
          Port[$3C5] := 1 shl ((x + i) and 3);
          asm
            push     ds
            mov      ax, 0A000h
            mov      es, ax
            mov      ax, ScrWidth
            mul      y
            mov      bx, x
            shr      bx, 2
            add      ax, bx
            mov      di, ax
            lds      si, P
            add      si, i
            mov      cx, w
            shr      cx, 2
          @@1:
            movsb
            add      si, 3
            loop     @@1
            pop      ds
          end;
        end;
        Inc(y);
      end;
    end;
  until (anz = 0) or (y = e);
  Seek(q, FileSize(q)-3*256-1);
  BlockRead(q, b, 3*256+1);
  if b[0] = 12 then begin
    for x := 1 to 3*256+1 do b[x] := b[x] shr 2;
    SetVGAPal(Ptr(Seg(b[1]), Ofs(b[1])), 0, 256);
  end;
  if DeAlloc(P) > 0 then Exit;
  Close(q);
end;*)

procedure StandardVideoMode(Num : Word); assembler;
asm
         mov       ax, Num
         int       10h
end;

{
------------------------------------------------------------------------------
}

constructor VASType.InitVAS;
begin
{  if MemAlloc(SprPtr, 8) > 0 then Exit;
  SpriteCount := 0;
  ClipX := 0;
  ClipY := 0;
  ClipW := ScrWidth;
  ClipH := 262144 div ScrWidth;
  Clip := False;}
end;

procedure VASType.LoadSprites(Path : String; Start, Count : Word);
var
  f : File;
  L : Longint;
  P, S : Pointer;
  i, W, H : Word;
begin
{  Assign(f,Path);
  Reset(f, 1);
  BlockRead(f,L,4);
  if L <> $f50fc457 then Exit;
  BlockRead(f,i,2);
  if Count = 0 then Count := i;
  if Start+Count > i then Exit;
  if SpriteCount > 0 then begin
    for i := 0 to SpriteCount-1 do begin
      Move(Mem[Seg(SprPtr^):Ofs(SprPtr^)+i*8], P, 4);
      W := MemW[Seg(SprPtr^):Ofs(SprPtr^)+i*8+4];
      H := MemW[Seg(SprPtr^):Ofs(SprPtr^)+i*8+6];
      if DeAlloc(P) > 0 then Exit;
    end;
    Dispose(SprPtr);
  end;
  if MemAlloc(SprPtr, Count*8) + MemAlloc(P, Count*4) > 0 then Exit;
  Seek(f,6+Start*4);
  BlockRead(f, Mem[Seg(P^):Ofs(P^)], Count*4);
  for i := 0 to Count-1 do begin
    Seek(f, MemL[Seg(P^):Ofs(P^)+i*4]);
    BlockRead(f, W, 2);
    BlockRead(f, H, 2);
    if MemAlloc(S, W*H*4) > 0 then Exit;
    MemW[Seg(SprPtr^):Ofs(SprPtr^)+i*8+4] := W;
    MemW[Seg(SprPtr^):Ofs(SprPtr^)+i*8+6] := H;
    Move(S, Mem[Seg(SprPtr^):Ofs(SprPtr^)+i*8], 4);
    BlockRead(f,Mem[Seg(S^):Ofs(S^)],W*H*4);
  end;
  SpriteCount := Count;
  if DeAlloc(P) > 0 then Exit;
  Close(f);}
end;

procedure VASType.SetClip(X, Y, W, H : Word);
begin
  ClipX := X;
  ClipY := Y;
  ClipW := W;
  ClipH := H;
end;

procedure VASType.PutSprite(SpriteX, SpriteY : Integer; Handle, Mode : Word);
var
  S, O, RW, RH, W, H, X, Y, B, C, i : Word;
begin
  S := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+2];
  O := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8  ];
  W := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4];
  H := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6];
  if (SpriteX < ClipX) and (SpriteY < ClipY) and
    (SpriteX+(W shl 2) > ClipX+(ClipW shl 2)) and
    (SpriteY+H > ClipY+ClipH) then begin
    for i := 0 to 3 do begin
      PutLayer(X shr 2, Y, W, H, S, O+i*W*H, ScrWidth, B, X and 3, Mode);
    end;
  end else PutSpr(SpriteX, SpriteY, W, H, S, O, ScrWidth, Mode);
end;

procedure VASType.ToggleSprite(SpriteX, SpriteY, Handle, Mode : Word);
begin
  Toggle(SpriteX, SpriteY,
    MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4],
    MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6],
    MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+2],
    MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8  ], ScrWidth, Mode);
end;

procedure VASType.FlipSpriteX(Handle : Word);
var
  P, S : Pointer;
  W, H : Word;
begin
{  if Handle >= SpriteCount then Exit;
  W := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4];
  H := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6];
  if MemAlloc(P, W*H*4) > 0 then Exit;
  Move(Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], S, 4);
  asm
    push     ds
    cld
    lds      si, S
    les      di, P
    mov      ax, W
    mul      H
    add      si, ax
    add      si, ax
    add      si, ax
    add      si, W
    dec      si
    mov      dx, ax
    mov      bx, 4
  @@1:
    mov      cx, H
  @@2:
    push     cx
    mov      cx, W
  @@3:
    mov      al, ds:[si]
    stosb
    dec      si
    loop     @@3
    add      si, W
    add      si, W
    pop      cx
    loop     @@2
    sub      si, dx
    sub      si, dx
    dec      bx
    cmp      bx, 0
    ja       @@1
    pop      ds
  end;
  if DeAlloc(S) > 0 then Exit;
  Move(P, Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], 4);}
end;

procedure VASType.FlipSpriteY(Handle : Word);
var
  P, S : Pointer;
  W, H : Word;
begin
{  if Handle >= SpriteCount then Exit;
  W := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4];
  H := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6];
  if MemAlloc(P, W*H*4) > 0 then Exit;
  Move(Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], S, 4);
  asm
    push     ds
    cld
    lds      si, S
    les      di, P
    mov      ax, W
    mul      H
    sub      ax, W
    add      si, ax
    mov      dx, ax
    mov      bx, 4
  @@1:
    mov      cx, H
  @@2:
    push     cx
    mov      cx, W
    shr      cx, 1
    rep      movsw
    test     W, 1
    je       @@3
    movsb
  @@3:
    sub      si, W
    sub      si, W
    pop      cx
    loop     @@2
    add      si, dx
    add      si, dx
    add      si, W
    add      si, W
    dec      bx
    cmp      bx, 0
    ja       @@1
    pop      ds
  end;
  if DeAlloc(S) > 0 then Exit;
  Move(P, Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], 4);}
end;

procedure VASType.AllocSprite(Handle, Width, Height : Word);
var
  P : Pointer;
begin
{  if (Handle > SpriteCount) then Exit
    else if Handle = SpriteCount then begin
    if MemAlloc(P, (SpriteCount+1)*8) > 0 then Exit;
    Move(SprPtr, P, SpriteCount*8);
    if DeAlloc(SprPtr) > 0 then Exit;
    SprPtr := P;
    Inc(SpriteCount);
  end else if SpriteCount > 0 then begin
    Move(Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], P, 4);
    if DeAlloc(P) > 0 then Exit;
  end else if MemAlloc(SprPtr, 8) > 0 then Exit;
  if MemAlloc(P, Width*Height*4) > 0 then Exit;
  Move(P, Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], 4);
  MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4] := Width;
  MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6] := Height;}
end;

procedure VASType.SetSpriteAddr(Handle, Width, Height : Word; Addr : Pointer);
var
  P : Pointer;
begin
{  if (Handle > SpriteCount) then Exit
    else if Handle = SpriteCount then begin
      if MemAlloc(P, (SpriteCount+1)*8) > 0 then Exit;
      Move(SprPtr^, P^, SpriteCount*8);
      if DeAlloc(SprPtr) > 0 then Exit;
      SprPtr := P;
      Inc(SpriteCount);
    end;
  Move(Addr, Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], 4);
  MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4] := Width;
  MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6] := Height;}
end;

function VASType.GetSpriteAddr(Handle : Word) : Pointer;
var
  P : Pointer;
begin
  Move(Mem[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8], P, 4);
  GetSpriteAddr := P;
end;

function VASType.GetMaxHandle : Word;
begin
  GetMaxHandle := SpriteCount-1;
end;

function VASType.GetSpriteWidth(Handle : Word) : Word;
begin
  GetSpriteWidth  := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+4] shl 2;
end;

function VASType.GetSpriteHeight(Handle : Word) : Word;
begin
  GetSpriteHeight := MemW[Seg(SprPtr^):Ofs(SprPtr^)+Handle*8+6];
end;

destructor VASType.DisposeAllSprites;
var
  i : Word;
  P : pointer;
begin
{  if SpriteCount > 0 then
    for i := 0 to SpriteCount-1 do begin
      Move(Mem[Seg(SprPtr^):Ofs(SprPtr^)+i*8], P, 4);
      if DeAlloc(P) > 0 then Exit;
    end;
  if DeAlloc(SprPtr) > 0 then Exit;}
end;

{
------------------------------------------------------------------------------
}

(*constructor BkgrType.InitBkgr(W, H : Word);
begin
  if MemAlloc(BkgrPtr, W*H*4) > 0 then Exit;
  Width := W; Height := H;
end;

procedure BkgrType.SaveBkgr(X, Y : Word);
begin
  GetSprite(X, Y, Width, Height, Seg(BkgrPtr^), Ofs(BkgrPtr^), ScrWidth);
end;

procedure BkgrType.RestoreBkgr(X, Y : Word);
begin
  PutSpr(X, Y, Width, Height, Seg(BkgrPtr^), Ofs(BkgrPtr^), ScrWidth, 0);
end;

destructor BkgrType.DisposeBkgr;
begin
  if DeAlloc(BkgrPtr) > 0 then Exit;
end;
*)
{
------------------------------------------------------------------------------
}

begin
  CRTC := MemW[$0000:$0463];
 { New(MC, InitVAS);
  MC^.SetSpriteAddr(0, 3, 12, @MCursor);
  asm
    mov      ax, Seg AssHand
    mov      es, ax
    mov      dx, Offset AssHand
    mov      ax, 0Ch
    mov      cx, 1
    int      33h
  end;}
end.