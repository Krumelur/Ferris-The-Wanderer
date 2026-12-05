program FerrisSetup;

uses Crt, Dos, Misc;

type SetupType = record
       SBInst, AdLibInst : Boolean;
       SBIOAddr, SBIRQ,
       DMACh,
       SampleRate        : Word;
       Use50Hz,
       JoyInst           : Boolean;
     end;

var i     : Byte;
    f     : file of SetupType;
    Setup : SetupType;
    Y     : Byte;
    Ch    : Char;

procedure Win(X, Y, W, H, FC, BC : Byte; Title : String);
var i, j : Byte;
begin
  TextBackground(BC);
  TextColor(BC);
  for i := Y to Y+H do begin
    GotoXY(X, i);
    for j := X to X+W do Write(' ');
  end;
  TextColor(FC);
  for i := X+1 to X+W-1 do begin
    GotoXY(i, Y);
    Write('Í');
    GotoXY(i, Y+H);
    Write('Í');
  end;
  for i := Y+1 to Y+H-1 do begin
    GotoXY(X, i);
    Write('º');
    GotoXY(X+W, i);
    Write('º');
  end;
  GotoXY(X, Y); Write('É');
  GotoXY(X+W, Y); Write('»');
  GotoXY(X+W, Y+H); Write('¼');
  GotoXY(X, Y+H); Write('È');
  if Title <> '' then begin
    i := X+W shr 1-Length(Title) shr 1;
    Dec(i);
    GotoXY(i, Y);
    Write('µ');
    Write(Title);
    Write('Æ');
  end;
end;

procedure WriteXY(X, Y, FC, BC : Byte; St : String);
begin
  TextBackground(BC);
  TextColor(FC);
  GotoXY(X, Y); Write(St);
end;

procedure WriteSetup;
begin
  if Setup.SBInst then WriteXY(20, 5, 3, 1, 'Sound Blaster')
    else WriteXY(20, 5, 3, 1, '         None');
  if Setup.AdLibInst then WriteXY(26, 6, 3, 1, '  AdLib')
    else WriteXY(26, 6, 3, 1, 'Speaker');
  if Setup.Use50Hz then WriteXY(30, 7, 3, 1, 'Yes')
    else WriteXY(30, 7, 3, 1, ' No');
  if Setup.JoyInst then WriteXY(30, 8, 3, 1, 'Yes')
    else WriteXY(30, 8, 3, 1, ' No');
end;

procedure WriteSBSettings;
begin
  TextColor(3);
  GotoXY(63, 11); Write(Setup.DMACh);
  GotoXY(60, 12);
  case Setup.SBIOAddr of
    $210 : Write('$210');
    $220 : Write('$220');
    $230 : Write('$230');
    $240 : Write('$240');
    $250 : Write('$250');
    $260 : Write('$260');
  end;
  GotoXY(63, 13); Write(Setup.SBIRQ);
  GotoXY(58, 14);
  case Setup.Samplerate of
    22000 : Write('  High');
    16000 : Write('Medium');
    12000 : Write('   Low');
  end;
end;

begin
  if not VGAInst then begin
    WriteLn('VGA board is required to run game and setup program!');
    WriteLn;
    Halt;
  end;
  CursorOff;
  TextBackground(Black);
  ClrScr;
  Win(1, 1, 79, 23, 15, 3, ' === FERRIS - The Wanderer SETUP === ');
  Win(5, 4, 29, 7, 14, 1, '');
  WriteXY(7, 5, 15, 1, 'Music');
  WriteXY(7, 6, 15, 1, 'Sound FX');
  WriteXY(7, 7, 15, 1, 'Interlace');
  WriteXY(7, 8, 15, 1, 'Joystick');
  WriteXY(7, 9, 15, 1, '           Save');
  WriteXY(7, 10, 15, 1, '           Quit');
  Assign(f, 'FERRIS.SET');
  {$I-} Reset(f); {$I+}
  if IOResult <> 0 then begin
    Setup.SBInst := False;
    Setup.AdLibInst := False;
    Setup.SBIOAddr := $220;
    Setup.SBIRQ := 7;
    Setup.DMACh := 1;
    Setup.SampleRate := 22000;
    Setup.Use50Hz := False;
    Setup.JoyInst := False;
  end else Read(f, Setup);
  WriteSetup;
  Y := 5;
  repeat
    TextColor(White);
    GotoXY(6, Y); Write('¯');
    GotoXY(33, Y); Write('®');
    Ch := ReadKey;
    GotoXY(6, Y); Write(' ');
    GotoXY(33, Y); Write(' ');
    case Ch of
      #72 : if Y > 5 then Dec(Y) else Y := 10;
      #80 : if Y < 10 then Inc(Y) else Y := 5;
      #13 : case Y of
              5 : if Setup.SBInst then Setup.SBInst := False
                    else begin
                      Win(40, 10, 25, 6, 14, 1, '');
                      WriteXY(42, 11, 15, 1, 'DMA channel');
                      WriteXY(42, 12, 15, 1, 'Base address');
                      WriteXY(42, 13, 15, 1, 'IRQ');
                      WriteXY(42, 14, 15, 1, 'Samplerate');
                      WriteXY(42, 15, 15, 1, '         Exit');
                      Setup.SBInst := True;
                      WriteSetup;
                      WriteSBSettings;
                      Y := 11;
                      repeat
                        TextColor(White);
                        GotoXY(41, Y); Write('¯');
                        GotoXY(64, Y); Write('®');
                        Ch := ReadKey;
                        GotoXY(41, Y); Write(' ');
                        GotoXY(64, Y); Write(' ');
                        case Ch of
                          #72 : if Y > 11 then Dec(Y) else Y := 15;
                          #80 : if Y < 15 then Inc(Y) else Y := 11;
                          #13 : case Y of
                                  11 : if Setup.DMACh = 0 then Setup.DMACh := 1
                                         else if Setup.DMACh = 1 then Setup.DMACh := 3
                                           else Setup.DMACh := 0;
                                  12 : if Setup.SBIOAddr < $260 then Inc(Setup.SBIOAddr, 16)
                                         else Setup.SBIOAddr := $210;
                                  13 : if Setup.SBIRQ = 2 then Setup.SBIRQ := 3
                                         else if Setup.SBIRQ = 3 then Setup.SBIRQ := 5
                                           else if Setup.SBIRQ = 5 then Setup.SBIRQ := 7
                                             else Setup.SBIRQ := 2;
                                  14 : if Setup.SampleRate = 12000 then Setup.SampleRate := 16000
                                         else if Setup.SampleRate = 16000 then Setup.SampleRate := 22000
                                           else Setup.SampleRate := 12000;
                                end;
                        end;
                        WriteSBSettings;
                      until (Ch = #13) and (Y = 15);
                      Win(40, 10, 25, 6, 3, 3, '');
                      Y := 5;
                    end;
              6 : Setup.AdLibInst := not Setup.AdLibInst;
              7 : Setup.Use50Hz := not Setup.Use50Hz;
              8 : Setup.JoyInst := not Setup.JoyInst;
              9 : begin
                    {$I-}
                    Rewrite(f);
                    Write(f, Setup);
                    {$I+}
                    if IOResult = 0 then begin
                      Sound(1000);
                      Delay(20);
                      Sound(700);
                      Delay(70);
                      NoSound;
                    end;
                  end;
            end;
    end;
    WriteSetup;
  until (Ch = #13) and (Y = 10);
  {$I-} Close(f); {$I+}
  i := IOResult;
  TextBackground(Black);
  ClrScr;
  TextColor(Yellow);
  TextBackground(Blue);
  Write('FERRIS - The Wanderer SETUP   Copyright (c) 1993 by MEGAHACK');
  TextColor(LightGray);
  TextBackground(Black);
  WriteLn;
  WriteLn;
  CursorOn;
end.