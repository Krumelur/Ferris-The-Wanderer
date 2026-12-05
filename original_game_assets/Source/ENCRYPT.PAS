uses Crt;

const LevelCodes : array[1..27] of String[9] = ('KISSME',
                                                'GEKKO',
                                                'XRATED',
                                                'DRUMBEAT',
                                                'POPCORN',
                                                'BASTARD',
                                                'SHAGGY',
                                                'HICHEATER',
                                                'BRAINDEAD',
                                                'SUCKER',
                                                'NOPANIC',
                                                'MIXEDUP',
                                                'SCUMM',
                                                'KICKME',
                                                'SWEETS',
                                                'KILLMARIO',
                                                'HEADACHE',
                                                'EXTASY',
                                                'LEVELCODE',
                                                'PASSION',
                                                'MELTDOWN',
                                                'KNOCKOUT',
                                                'REDROSE',
                                                'MOONWALK',
                                                'ERROR',
                                                'RESTLESS',
                                                'TOMCAT');

var i, j : Byte;
    St   : String[9];

begin
  ClrScr;
  for i := 1 to 27 do begin
    St := '         ';
    for j := 1 to Length(LevelCodes[i]) do St[j] := Chr(155-Ord(LevelCodes[i, j])+j);
    if i < 25 then begin
      GotoXY(1, i); Write(i:2, '  ', LevelCodes[i]);
      GotoXY(14, i); Write(' - ', St);
    end else begin
      GotoXY(40, i-24); Write(i:2, '  ', LevelCodes[i]);
      GotoXY(53, i-24); Write(' - ', St);
    end;
  end;
  ReadKey;
end.