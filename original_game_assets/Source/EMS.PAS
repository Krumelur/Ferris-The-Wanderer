unit EMS;

interface

var EMSPageFrameSeg : Word;

function EMSInst : Boolean;
function EMSVersion : Integer;
function TotalEMSPages : Word;
function FreeEMSPages : Integer;
function GetEMSPageFrameSeg : Word;
function EMSAlloc(Pages : Word) : Integer;
function EMSDeAlloc(Handle : Word) : Integer;
function EMSToPageframe(Handle, LogPage : Word; PhysPage : Byte) : Integer;
function EMSSaveMap(Handle : Word) : Integer;
function EMSRestoreMap(Handle : Word) : Integer;
function EMSPageAddr(Page : Word) : Pointer;

implementation

uses Dos;

function EMSInst : Boolean;
var R  : Registers;
    St : String[8];
begin
  R.AH := $35;
  R.AL := $67;
  MsDos(R);
  Mem[Seg(St):Ofs(St)] := 8;
  Move(Mem[R.ES:10], Mem[Seg(St):Ofs(St)+1], 8);
  EMSInst := St = 'EMMXXXX0';
end;

function EMSVersion : Integer; assembler;
asm
         mov       ah, 46h
         int       67h
         mov       ah, al
         shr       al, 4
         mov       bl, 10
         mul       bl
         and       ah, 15
         add       al, ah
         xor       ah, ah
end;

function TotalEMSPages : Word; assembler;
asm
         mov       ah, 42h
         int       67h
         mov       ax, dx
end;

function FreeEMSPages : Integer; assembler;
asm
         mov       ah, 42h
         int       67h
         mov       ax, bx
end;

function GetEMSPageFrameSeg : Word; assembler;
asm
         mov       ah, 41h
         int       67h
         mov       ax, bx
end;

function EMSAlloc(Pages : Word) : Integer; assembler;
asm
         mov       ah, 43h
         mov       bx, Pages
         int       67h
         and       ah, ah
         jz        @@1
         mov       dx, -1
  @@1:
         mov       ax, dx
end;

function EMSDeAlloc(Handle : Word) : Integer; assembler;
asm
         mov       ah, 45h
         mov       dx, Handle
         int       67h
         xor       al, al
         and       ah, ah
         jz        @@1
         mov       ax, -1
  @@1:
end;

function EMSToPageframe(Handle, LogPage : Word; PhysPage : Byte) : Integer; assembler;
asm
         mov       ah, 44h
         mov       al, PhysPage
         mov       bx, LogPage
         mov       dx, Handle
         int       67h
         xor       al, al
         and       ah, ah
         jz        @@1
         mov       ax, -1
  @@1:
end;

function EMSSaveMap(Handle : Word) : Integer; assembler;
asm
         mov       ah, 47h
         mov       dx, Handle
         int       67h
         and       ah, ah
         jz        @@1
         mov       ax, -1
  @@1:
end;

function EMSRestoreMap(Handle : Word) : Integer; assembler;
asm
         mov       ah, 48h
         mov       dx, Handle
         int       67h
         and       ah, ah
         jz        @@1
         mov       ax, -1
  @@1:
end;

function EMSPageAddr(Page : Word) : Pointer;
begin
  EMSPageAddr := Ptr(EMSPageframeSeg+(Page shl 10), 0);
end;

begin
  EMSPageframeSeg := GetEMSPageframeSeg;
end.