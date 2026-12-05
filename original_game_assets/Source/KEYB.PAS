unit Keyb;

interface

const ScEsc        = $01;
      Sc1          = $02;
      Sc2          = $03;
      Sc3          = $04;
      Sc4          = $05;
      Sc5          = $06;
      Sc6          = $07;
      Sc7          = $08;
      Sc8          = $09;
      Sc9          = $0A;
      Sc0          = $0B;
      ScSS         = $0C;
      ScAcs        = $0D;
      ScTab        = $0F;
      ScQ          = $10;
      ScW          = $11;
      ScE          = $12;
      ScR          = $13;
      ScT          = $14;
      ScZ          = $15;
      ScU          = $16;
      ScI          = $17;
      ScO          = $18;
      ScP          = $19;
      ScUE         = $1A;
      ScPlus       = $1B;
      ScBkSpace    = $0E;
      ScCtrl       = $1D;
      ScA          = $1E;
      ScS          = $1F;
      ScD          = $20;
      ScF          = $21;
      ScG          = $22;
      ScH          = $23;
      ScJ          = $24;
      ScK          = $25;
      ScL          = $26;
      ScOE         = $27;
      ScAE         = $28;
      ScLess       = $29;
      ScLShift     = $2A;
      ScSpace      = $39;
      ScCapsLock   = $3A;
      ScF1         = $3B;
      ScF2         = $3C;
      ScF3         = $3D;
      ScF4         = $3E;
      ScF5         = $3F;
      ScF6         = $40;
      ScF7         = $41;
      ScF8         = $42;
      ScF9         = $43;
      ScF10        = $44;
      ScF11        = $D9;
      ScF12        = $DA;
      ScScrollLock = $46;
      ScReturn     = $1C;
      ScNumber     = $2B;
      ScY          = $2C;
      ScX          = $2D;
      ScC          = $2E;
      ScV          = $2F;
      ScB          = $30;
      ScN          = $31;
      ScM          = $32;
      ScComma      = $33;
      ScFStop      = $34;
      ScHyphen     = $35;
      ScRShift     = $36;
      ScPrtScr     = $37;
      ScAlt        = $38;
      ScHome       = $47;
      ScUp         = $48;
      ScPgUp       = $49;
      ScNumMinus   = $4A;
      ScLeft       = $4B;
      ScNum5       = $4C;
      ScRight      = $4D;
      ScNumPlus    = $4E;
      ScEnd        = $4F;
      ScDown       = $50;
      ScPgDn       = $51;
      ScIns        = $52;
      ScDel        = $53;
      ScNumLock    = $45;

var KeyBuffer   : Word;

function GetKey(Num : Word) : Boolean;
procedure SetKey(Num : Word; Pressed : Boolean);
procedure ClearAllKeys;
procedure ClearInt9;
procedure RestoreInt9;
procedure InitKeyboard;
procedure DisposeKeyboard;

implementation

uses Crt, Dos;

var OldExitProc : Pointer;
    OldInt9     : procedure;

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

procedure AskKeyboard; interrupt; assembler;
asm
         mov       di, 041Ah
         xor       ax, ax
         mov       es, ax
         mov       ax, 30
         stosw
         stosw
         xor       ah, ah
         in        al, 60h
         cmp       al, 128
         jae       @@1
         mov       di, ax
         mov       es, KeyBuffer
         stosb
         jmp       @@2
  @@1:
         sub       al, 128
         mov       di, ax
         mov       es, KeyBuffer
         xor       al, al
         stosb
  @@2:
         mov       ax, 20h
         out       20h, ax
end;

function GetKey(Num : Word) : Boolean; assembler;
asm
         push      ds
         mov       si, Num
         mov       ax, KeyBuffer
         mov       ds, ax
         lodsb
         xor       ah, ah
    {     and       al, al
         jz        @@1
         mov       ax, 1
  @@1:}
         pop       ds
end;

procedure SetKey(Num : Word; Pressed : Boolean); assembler;
asm
         mov       di, Num
         mov       es, KeyBuffer
         mov       al, Pressed
         stosb
end;

procedure ClearAllKeys; assembler;
asm
         xor       di, di
         mov       es, KeyBuffer
         xor       al, al
         mov       cx, 128
         rep       stosb
end;

procedure ClearInt9;
begin
  SetIntVec($09, @AskKeyboard);
end;

procedure RestoreInt9;
begin
  SetIntVec($09, @OldInt9);
  MemW[$0000:$041C] := 30;
  MemW[$0000:$041A] := 30;
end;

procedure InitKeyboard;
begin
  GetIntVec($09, @OldInt9);
  KeyBuffer := MemAlloc(128);
  FillChar(Mem[KeyBuffer:0], 128, 0);
  SetIntVec($09, @AskKeyboard);
end;

procedure DisposeKeyboard;
begin
  SetIntVec($09, @OldInt9);
  DeAlloc(KeyBuffer);
end;

end.