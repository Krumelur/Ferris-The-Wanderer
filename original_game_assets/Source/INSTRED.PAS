program InstrumentEditor;

uses Crt, Misc, VAS, AdLib;

type InstrType = array[0..29] of record
       Value     : array[0..1, 0..13] of Byte;
     end;

const MaxValue : array[0..13] of Byte = (1, 1, 1, 1, 15, 3, 63, 15, 15, 15, 15, 3, 7, 1);

var Instr     : InstrType;
    f         : file of InstrType;
    ActInstr  : Byte;
    ActValue  : Byte;
    X, Y,
    ActCell   : Byte;
    Transpose,
    Octave    : Byte;
    Tone      : Boolean;
    VMem      : array[0..24, 0..79, 0..1] of Byte absolute $B800:$0000;
    i         : Byte;
    FileName,
    Ext       : String;
    Ch        : Char;

procedure Shade(X, Y, W, FC, BC : Byte);
var i : Byte;
begin
  for i := X to X+W-1 do VMem[Y-1, i-1, 1] := BC shl 4+FC;
end;

procedure ReadSt(X, Y, Len : Byte; var St : String);
var Ch : Char;
    i  : Byte;
begin
  GotoXY(X+1, Y);
  CursorOn;
  FillChar(St, Len+1, #32);
  Mem[Seg(St):Ofs(St)] := Len;
  i := 1;
  repeat
    Ch := UpCase(ReadKey);
    case Ch of
      'A'..'Z',
      '0'..'9',
      '-', '_' : if i <= Len then begin
                   St[i] := Ch;
                   GotoXY(X+i, Y); Write(Ch);
                   Inc(i);
                 end;
      #8       : if i > 1 then begin
                   Dec(i);
                   St[i] := ' ';
                   GotoXY(X+i, Y); Write(' ');
                   GotoXY(X+i, Y);
                 end;
    end;
  until Ch = #13;
  Mem[Seg(St):Ofs(St)] := i-1;
  CursorOff;
end;

procedure WriteSt(X, Y, FC, BC : Byte; St : String);
begin
  TextColor(FC);
  TextBackground(BC);
  GotoXY(X, Y);
  Write(St);
end;

procedure WriteNum(X, Y, FC, BC : Byte; Num : Integer);
begin
  TextColor(FC);
  TextBackground(BC);
  GotoXY(X, Y);
  Write('  ');
  GotoXY(X, Y);
  Write(Num);
end;

procedure WriteValues;
var i, j : Byte;
begin
  WaitVRetrace;
  for i := 0 to 4 do
    for j := 0 to 1 do WriteNum(35+j*28, 5+i, 7, 0, Instr[ActInstr].Value[j, i]);
  for i := 0 to 1 do
    for j := 0 to 1 do WriteNum(35+j*28, 11+i, 7, 0, Instr[ActInstr].Value[j, 5+i]);
  for i := 0 to 4 do
    for j := 0 to 1 do WriteNum(35+j*28, 14+i, 7, 0, Instr[ActInstr].Value[j, 7+i]);
  for i := 0 to 1 do
    for j := 0 to 1 do WriteNum(35+j*28, 20+i, 7, 0, Instr[ActInstr].Value[j, 12+i]);
end;

procedure PlayTone;
begin
  ToneOff(0);
  for i := 0 to 1 do begin
    SetSoundChar(i, Instr[ActInstr].Value[i, 0], Instr[ActInstr].Value[i, 1],
                    Instr[ActInstr].Value[i, 2], Instr[ActInstr].Value[i, 3],
                    Instr[ActInstr].Value[i, 4]);
    SetVolumeSlide(i, Instr[ActInstr].Value[i, 5], Instr[ActInstr].Value[i, 6]);
    SetEnvelopeParams(i, Instr[ActInstr].Value[i, 7], Instr[ActInstr].Value[i, 8],
                         Instr[ActInstr].Value[i, 9], Instr[ActInstr].Value[i, 10],
                         Instr[ActInstr].Value[i, 11]);
    SetInstrParams(Instr[ActInstr].Value[0, 11], Instr[ActInstr].Value[0, 12]);
  end;
  SetInstr(0);
  ToneOn(0, Transpose, Octave);
end;

procedure SaveFile;
begin
  Assign(f, FileName+'.'+Ext);
  Rewrite(f);
  Write(f, Instr);
  Close(f);
end;

procedure LoadFile;
var i : Byte;
begin
  {$I-}
  Assign(f, FileName+'.'+Ext);
  Reset(f);
  Read(f, Instr);
  i := IOResult;
  Close(f);
  {$I+}
  WriteValues;
end;

procedure Initialize;
begin
  Assign(f, 'INSTRED.DAT');
  {$I-} Reset(f); {$I+}
  if IOResult <> 0 then begin
    FillChar(Instr, SizeOf(Instr), 0);
    Rewrite(f);
    Write(f, Instr);
    Close(f);
  end else begin
    Read(f, Instr);
    Close(f);
  end;
  CursorOff;
  ClrScr;
  WriteSt(9, 1, 14, 1, '  === AdLib-FM-Sound-Editor Copyright (c) 1993 by MEGAHACK ===  ');
  WriteSt(30, 3, 8, 0, 'Modulator cell              Carrier cell');
  WriteSt(1,  5, 8, 0, 'Frequency vibration  :');
  WriteSt(1,  6, 8, 0, 'Amplitude vibration  :');
  WriteSt(1,  7, 8, 0, 'Envelope type        :');
  WriteSt(1,  8, 8, 0, 'Rate offset          :');
  WriteSt(1,  9, 8, 0, 'Frequency multiplier :');
  WriteSt(1, 11, 8, 0, 'Relative volume slide:');
  WriteSt(1, 12, 8, 0, 'Absolute volume slide:');
  WriteSt(1, 14, 8, 0, 'Attack rate          :');
  WriteSt(1, 15, 8, 0, 'Decay rate           :');
  WriteSt(1, 16, 8, 0, 'Sustain level        :');
  WriteSt(1, 17, 8, 0, 'Release rate         :');
  WriteSt(1, 18, 8, 0, 'Wave type            :');
  WriteSt(1, 20, 8, 0, 'Feedback             :');
  WriteSt(1, 21, 8, 0, 'Connection           :');
  WriteSt(1, 22, 8, 0, '旼컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴커');
  WriteSt(1, 23, 8, 0, '� F1 File: INSTRED .DAT   F2 Save   F3 Load   F4 Tone: On   +/- Instrument: 0  �');
  WriteSt(1, 24, 8, 0, '읕컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴컴켸');
  WriteSt(1, 25, 8, 0, 'Transpose: 147   Octave: 10');
  Shade(12, 23, 8, 7, 0);
  Shade(21, 23, 3, 7, 0);
  Shade(30, 23, 4, 7, 0);
  Shade(40, 23, 4, 7, 0);
  Shade(56, 23, 3, 7, 0);
  Shade(77, 23, 2, 7, 0);
  Shade(12, 25, 3, 7, 0);
  Shade(26, 25, 2, 7, 0);
  Y := 5;
  ActCell := 0;
  ActValue := 0;
  WriteValues;
  Transpose := 147; Octave := 10;
  Tone := True;
  FileName := 'INSTRED'; Ext := 'DAT';
end;

procedure Done;
begin
  ToneOff(0);
  ClearAllChannels;
  ResetAdLib;
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;
  WriteLn('AdLib-FM-Sound-Editor Copyright (c) 1993 by MEGAHACK');
  WriteLn;
  CursorOn;
end;

{ --------------------------------[ MAIN ]---------------------------------- }

begin
  Initialize;
  repeat
    Shade(1, Y, 22, 15, 3);
    Shade(ActCell*28+33, Y, 5, 15, 3);
    if Tone then PlayTone;
    Ch := UpCase(ReadKey);
    Shade(1, Y, 22, 8, 0);
    Shade(ActCell*28+33, Y, 5, 7, 0);
    case Ch of
      #72 : if Y = 5 then begin Y := 21; ActValue := 13; end
              else if Y = 11 then begin Y := 9; ActValue := 4; end
                else if Y = 14 then begin Y := 12; ActValue := 6; end
                  else if Y = 20 then begin Y := 18; ActValue := 10; end
                    else begin
                      Dec(Y); Dec(ActValue);
                    end;
      #80 : if Y = 9 then begin Y := 11; ActValue := 5; end
              else if Y = 12 then begin Y := 14; ActValue := 7; end
                else if Y = 18 then begin Y := 20; ActValue := 10; end
                  else if Y = 21 then begin Y := 5; ActValue := 11; end
                    else begin
                      Inc(Y); Inc(ActValue);
                    end;
      #75 : begin
              if (Y >= 5) and (Y <= 9) and (Instr[ActInstr].Value[ActCell, Y-5] > 0) then
                Dec(Instr[ActInstr].Value[ActCell, Y-5])
              else if (Y >= 11) and (Y <= 12) and (Instr[ActInstr].Value[ActCell, Y-6] > 0) then
                Dec(Instr[ActInstr].Value[ActCell, Y-6])
              else if (Y >= 14) and (Y <= 18) and (Instr[ActInstr].Value[ActCell, Y-7] > 0) then
                Dec(Instr[ActInstr].Value[ActCell, Y-7])
              else if (Y >= 20) and (Y <= 21) and (Instr[ActInstr].Value[ActCell, Y-8] > 0) then
                Dec(Instr[ActInstr].Value[ActCell, Y-8]);
              WriteValues;
            end;
      #77 : begin
              if (Y >= 5) and (Y <= 9) and (Instr[ActInstr].Value[ActCell, Y-5] < MaxValue[Y-5]) then
                Inc(Instr[ActInstr].Value[ActCell, Y-5])
              else if (Y >= 11) and (Y <= 12) and (Instr[ActInstr].Value[ActCell, Y-6] < MaxValue[Y-6]) then
                Inc(Instr[ActInstr].Value[ActCell, Y-6])
              else if (Y >= 14) and (Y <= 18) and (Instr[ActInstr].Value[ActCell, Y-7] < MaxValue[Y-7]) then
                Inc(Instr[ActInstr].Value[ActCell, Y-7])
              else if (Y >= 20) and (Y <= 21) and (Instr[ActInstr].Value[ActCell, Y-8] < MaxValue[Y-8]) then
                Inc(Instr[ActInstr].Value[ActCell, Y-8]);
              WriteValues;
            end;
      #32 : if ActCell = 0 then ActCell := 1 else ActCell := 0;
      #59 : begin
              for i := 0 to 7 do WriteSt(12+i, 23, 7, 0, ' ');
              ReadSt(11, 23, 8, FileName);
              if FileName = '' then FileName := 'INSTRED';
              WriteSt(12, 23, 7, 0, FileName);
              for i := 0 to 2 do WriteSt(21+i, 23, 7, 0, ' ');
              ReadSt(20, 23, 3, Ext);
              if Ext = '' then Ext := 'DAT';
              WriteSt(21, 23, 7, 0, Ext);
            end;
      #60 : SaveFile;
      #61 : LoadFile;
      #62 : begin
              Tone := not Tone;
              if Tone then begin
                WriteSt(56, 23, 7, 0, 'On ');
                PlayTone;
              end else begin
                  WriteSt(56, 23, 7, 0, 'Off');
                  ClearAllChannels;
                  ToneOff(0);
                  Tone := False;
                end;
            end;
      '+' : begin
              if ActInstr < 29 then Inc(ActInstr)
                else ActInstr := 0;
              WriteNum(77, 23, 7, 0, ActInstr);
              WriteValues;
            end;
      '-' : begin
              if ActInstr > 0 then Dec(ActInstr)
                else ActInstr := 29;
              WriteNum(77, 23, 7, 0, ActInstr);
              WriteValues;
            end;
      ',' : begin
              if Transpose > 24 then Dec(Transpose) else Transpose := 174;
              WriteSt(12, 25, 7, 0, '   ');
              WriteNum(12, 25, 7, 0, Transpose);
            end;
      '.' : begin
              if Transpose < 174 then Inc(Transpose) else Transpose := 24;
              WriteSt(12, 25, 7, 0, '   ');
              WriteNum(12, 25, 7, 0, Transpose);
            end;
      'O' : begin
              if Octave < 20 then Inc(Octave) else Octave := 0;
              WriteSt(26, 25, 7, 0, '  ');
              WriteNum(26, 25, 7, 0, Octave);
            end;
    end;
  until Ch = #27;
  Done;
end.