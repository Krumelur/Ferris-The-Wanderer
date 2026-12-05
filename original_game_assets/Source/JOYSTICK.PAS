unit Joystick;

interface

var JoyX, JoyY             : Integer;
    JoyButton1, JoyButton2 : Boolean;

function  JoystickInstalled : Boolean;
procedure GetJoystick;

implementation

function JoystickInstalled : Boolean; assembler;
asm
         mov       ah, 84h
         mov       dx, 1
         int       15h
         xor       ax, ax
         jc        @@0
         mov       ax, 1
  @@0:
end;

procedure GetJoystick; assembler;
asm
         cli
         mov       JoyX, 0
         mov       JoyY, 0
         mov       dx, 201h
         mov       al, 0FFh
         out       dx, al
  @@0:
         inc       JoyX
         in        al, dx
         test      al, 1
         jnz       @@0
  @@1:
         in        al, dx
         test      al, 3
         jnz       @@1
         xor       al, al
         out       dx, al
  @@2:
         inc       JoyY
         in        al, dx
         test      al, 2
         jnz       @@2
  @@3:
         in        al, dx
         test      al, 3
         jnz       @@3
         in        al, dx
         mov       bl, al
         and       al, 10h
         xor       al, 10h
         mov       JoyButton1, al
         and       bl, 20h
         xor       bl, 20h
         mov       JoyButton2, bl
         sti
end;

begin
  JoyButton1 := False; JoyButton2 := False;
end.
