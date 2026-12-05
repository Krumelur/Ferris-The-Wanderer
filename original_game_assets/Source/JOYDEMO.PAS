uses Crt, Joystick;

begin
 ClrScr;
 repeat
   GetJoystick;
   GotoXY(30, 12); Write('X ', JoyX,'  ');
   GotoXY(50, 12); Write('Y ', JoyY,'  ');
   GotoXY(30, 14); Write('Button 1 ', JoyButton1,'  ');
   GotoXY(50, 14); Write('Button 2 ', JoyButton2,'  ');
 until Port[$60] < $80;
end.
