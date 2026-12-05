uses Crt;

const Passwords               : array[1..27] of String[9] = ('QTKLS\',
                                                             'UXSTQ',
                                                             'DK]K[]',
                                                             'XKIR^\aO',
                                                             'LNN\QOT',
                                                             'Z\KK_O^',
                                                             'IU]XYH',
                                                             'TT[W[`N^R',
                                                             'ZK]VR]]b`',
                                                             'IH[T[O',
                                                             'NNN^RX_',
                                                             'OTFZ\LR',
                                                             'IZIRS',
                                                             'QT[TS\',
                                                             'IFYZLN',
                                                             'QTRSS`PZU',
                                                             'TX][_^Z^',
                                                             'WEJ^MH',
                                                             'PXHZT^S__',
                                                             'L\KLWRT',
                                                             'OXRK\RKU',
                                                             'QOO\URMO',
                                                             'JXZMQN]',
                                                             'ONOQI`VX',
                                                             'WKLPN',
                                                             'JXKKT\OP',
                                                             'HNQ\_M');

var i, j : Byte;
    St   : String[9];

begin
  ClrScr;
  for i := 1 to 27 do begin
    St := '         ';
    for j := 1 to Length(Passwords[i]) do St[j] := Chr(155+j-Ord(Passwords[i, j]));
    if i < 25 then begin
      GotoXY(1, i); Write(i:2, '  ', Passwords[i]);
      GotoXY(14, i); Write(' - ', St);
    end else begin
      GotoXY(40, i-24); Write(i:2, '  ', Passwords[i]);
      GotoXY(53, i-24); Write(' - ', St);
    end;
  end;
  ReadKey;
end.

