unit AdLib;
{$Q-,R-}

interface

function  AdLibInstalled : Boolean;
procedure ResetAdLib;
procedure ToneOn(Channel, Transpose, Octave : Byte);
procedure ToneOff(Channel : Byte);
procedure SetSoundChar(Cell, FS, AS, HF, RO, FM : Byte);
procedure SetVolumeSlide(Cell, Rel, Abs : Byte);
procedure SetEnvelopeParams(Cell, AR, DR, SL, RR, WF : Byte);
procedure SetInstrParams(RV, VA : Byte);
procedure SetInstr(Channel : Byte);
procedure ClearAllChannels;
procedure SetRhythmControl(Mode, Bass, Snare, Tom, Cymbal, HiHat, AMDepth, VIBDepth : Byte);
procedure LoadFX(FileName : String);
procedure SetFXToChannel(FXNum, Channel : Byte);
procedure WriteAdLib(Register, Data : Byte);

implementation

uses Crt;

type AdLibInstrType = array[0..29] of record
       Value     : array[0..1, 0..13] of Byte;
     end;

const AdLibAddr : Word = $388;

var SoundChar,
    VolumeSlide    : array[0..1] of Byte;
    EnvelopeParams : array[0..1, 0..2] of Byte;
    InstrParams    : Byte;
    AdLibInstr     : AdLibInstrType;

procedure WriteAdLib(Register, Data : Byte); assembler;
asm
          mov      dx, AdLibAddr
          mov      al, Register
          out      dx, al
          mov      cx, 4
  @@1:
          in       al, dx
          loop     @@1
          inc      dx
          mov      al, Data
          out      dx, al
          dec      dx
          mov      cx, 25
  @@2:
          in       al, dx
          loop     @@2
end;

function AdLibInstalled : Boolean;
var i, j : Word;
begin
  WriteAdLib(4, $60);
  WriteAdLib(4, $80);
  i := Port[AdLibAddr];
  WriteAdLib(2, $FF);
  WriteAdLib(4, $21);
  Delay(10);
  j := Port[AdLibAddr];
  WriteAdLib(4, $60);
  WriteAdLib(4, $80);
  AdLibInstalled := ((i and $E0) = 0) and ((j and $E0) = $C0);
end;

procedure ToneOn(Channel, Transpose, Octave : Byte);
begin
  WriteAdLib($A0+Channel, Transpose);
  WriteAdLib($B0+Channel, $20+Octave);
end;

procedure ToneOff(Channel : Byte);
begin
  WriteAdLib($B0+Channel, 0);
end;

procedure SetSoundChar(Cell, FS, AS, HF, RO, FM : Byte);
{ Cell : 0 = Modulatorzelle, 1 = Tr„gerzelle }
{ FS   : Frequenzschwingung                  }
{ AS   : Amplitudenschwingung                }
{ HF   : Hllkurvenform                      }
{ RO   : Rate Offset                         }
{ FM   : Frequenz Muliplikator               }
var i : Byte;
begin
  SoundChar[Cell] := FS*128+AS*64+HF*32+RO*16+FM;
end;

procedure SetVolumeSlide(Cell, Rel, Abs : Byte);
{ Cell  : 0 = Modulatorzelle, 1 = Tr„gerzelle }
{ Rel   : Relative Lautst„rkeverminderung     }
{ Abs   : Absolute Lautst„rkeverminderung     }
begin
  VolumeSlide[Cell] := Rel*64+Abs;
end;

procedure SetEnvelopeParams(Cell, AR, DR, SL, RR, WF : Byte);
{ Cell  : 0 = Modulatorzelle, 1 = Tr„gerzelle }
{ AR    : Ansiegszeit                         }
{ DR    : Abfallzeit                          }
{ SL    : Halteniveau                         }
{ RR    : Nachklingzeit                       }
{ WF    : Wellenform                          }
begin
  EnvelopeParams[Cell, 0] := AR*16+DR;
  EnvelopeParams[Cell, 1] := SL*16+RR;
  EnvelopeParams[Cell, 2] := WF;
end;

procedure SetInstrParams(RV, VA : Byte);
{ RV    : Rckkopplungsverst„rkung            }
{ VA    : Verbindungsart (0 = FM/1 = Additiv) }
begin
  InstrParams := RV*2+VA;
end;

procedure SetInstr(Channel : Byte);
var ModOfs, CarrierOfs : Byte;
begin
  ModOfs := Channel;
  if (Channel >= 3) and (Channel <= 5) then ModOfs := Channel+5
    else if (Channel >= 6) and (Channel <= 8) then ModOfs := Channel+10;
  CarrierOfs := ModOfs+3;
  WriteAdLib($20+ModOfs, SoundChar[0]);
  WriteAdLib($20+CarrierOfs, SoundChar[1]);
  WriteAdLib($40+ModOfs, VolumeSlide[0]);
  WriteAdLib($40+CarrierOfs, VolumeSlide[1]);
  WriteAdLib($60+ModOfs, EnvelopeParams[0, 0]);
  WriteAdLib($60+CarrierOfs, EnvelopeParams[1, 0]);
  WriteAdLib($80+ModOfs, EnvelopeParams[0, 1]);
  WriteAdLib($80+CarrierOfs, EnvelopeParams[1, 1]);
  WriteAdLib($E0+ModOfs, EnvelopeParams[0, 2]);
  WriteAdLib($E0+CarrierOfs, EnvelopeParams[1, 2]);
  WriteAdLib($C0+Channel, InstrParams);
end;

procedure ClearAllChannels;
var i : Byte;
begin
  for i := 0 to 8 do begin
    SetVolumeSlide(i, 3, 63); SetVolumeSlide(1, 3, 63);
    SetInstr(i);
    ToneOn(i, 174, 10);
    ToneOff(i);
  end;
end;

procedure ResetAdLib;
var i : Byte;
begin
  for i := 0 to 8 do WriteAdLib($B0+i, 0);
end;

procedure SetRhythmControl(Mode, Bass, Snare, Tom, Cymbal, HiHat, AMDepth, VIBDepth : Byte);
{ Mode : 1 = Percussive / 0 = Melodic }
begin
  WriteAdLib($BD, AMDepth*128+VIBDepth*64+Mode*32+Bass*16+Snare*8+Tom*4+Cymbal*2+HiHat);
  if Mode = 1 then begin
    WriteAdLib($B6, 0);
    WriteAdLib($B7, 0);
    WriteAdLib($B8, 0);
  end;
end;

procedure LoadFX(FileName : String);
var f          : file of AdLibInstrType;
    i          : Byte;
begin
  {$I-}
  Assign(f, FileName);
  Reset(f);
  Read(f, AdLibInstr);
  Close(f);
  i := IOResult;
  {$I+}
end;

procedure SetFXToChannel(FXNum, Channel : Byte);
var i : Byte;
begin
  for i := 0 to 1 do begin
    SetSoundChar(i, AdLibInstr[FXNum].Value[i, 0], AdLibInstr[FXNum].Value[i, 1],
                    AdLibInstr[FXNum].Value[i, 2], AdLibInstr[FXNum].Value[i, 3],
                    AdLibInstr[FXNum].Value[i, 4]);
    SetVolumeSlide(i, AdLibInstr[FXNum].Value[i, 5], AdLibInstr[FXNum].Value[i, 6]);
    SetEnvelopeParams(i, AdLibInstr[FXNum].Value[i, 7], AdLibInstr[FXNum].Value[i, 8],
                         AdLibInstr[FXNum].Value[i, 9], AdLibInstr[FXNum].Value[i, 10],
                         AdLibInstr[FXNum].Value[i, 11]);
    SetInstrParams(AdLibInstr[FXNum].Value[0, 11], AdLibInstr[FXNum].Value[0, 12]);
  end;
  SetInstr(Channel);
end;

begin
  WriteAdLib(8, 0); { Set music mode }
end.