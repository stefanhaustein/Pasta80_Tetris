// ****************************************************************************************************************
//
// Utilities
//
//  Part of the simple Tetris game, Copyright 2026 Mike Dailly
//
//  Released under MIT License 
//  https://opensource.org/license/mit
//
// ****************************************************************************************************************

// *********************************************************************************************************
//	Set Game State
// *********************************************************************************************************
procedure SetState( state : eState );
begin
  gGameState:=state;
end;


// *********************************************************************************************************
//	Clear the tilemap screen
// *********************************************************************************************************
procedure CLS;
begin
  FillChar(gScreen, SizeOf(gScreen), 0);
  TextBackground(gTileColors[0]);
  ClrScr;
end;

// *********************************************************************************************************
//  	Print text to the screen
//  	In:  x,y = coordinate
//      	 txt = text to print. Only numbers and UPPERCASE letters
// *********************************************************************************************************
procedure Print(x,y : byte; txt : string);
var xx,len,i : byte;
    ch : char;
begin

  len:=length(txt);
  for xx:=1 to len do
  begin
    i:=0;     // space
    ch:=txt[xx];   
    if((ch>='0') and (ch<='9')) then
      begin
        i:=(ord(ch)-ord('0'))+9;           // numbers start at 8
      end
    else
    if((ch>='A') and (ch<='Z')) then
      begin
        i:=(ord(ch)-ord('A'))+19;          // Letters start at 18
      end
    else
    if ch='-' then
      i:=45
    else
      i:=0;                                // space or unknown

    SetTile(x,y,i);
    Inc(x);

  end;
end;


// *********************************************************************************************************
//  	Print text to the screen from right to left (align right)
//  	In:  x,y	= coordinate
//         txt	= text to print. Only numbers and UPPERCASE letters
// *********************************************************************************************************
procedure PrintLeft(x,y : byte; txt : string);
var xx,len,i : byte;
    ch : char;
begin

  len:=length(txt);
  for xx:=len downto 1 do
  begin
    i:=0;     // space
    ch:=txt[xx];   
    if((ch>='0') and (ch<='9')) then
      begin
        i:=(ord(ch)-ord('0'))+9;           // numbers start at 8
      end
    else
    if((ch>='A') and (ch<='Z')) then
      begin
        i:=(ord(ch)-ord('A'))+19;          // Letters start at 18
      end
    else
    if ch='-' then
      i:=45
    else
      i:=0;                                // space or unknown

    SetTile(x,y,i);
    Dec(x);

  end;
end;


// *********************************************************************************************************
//	Create out tileset, and setup the palette
// *********************************************************************************************************
procedure CreateTiles;
begin
  OpenGraph(256, 192, 256);
  gTileW := TextWidth('A');
  gTileH := TextHeight('A');
  if gTileW < 1 then gTileW := 1;
  if gTileH < 1 then gTileH := 1;

  // Match tiles.pal RGB333 colors
  gTileColors[0] := RGBToColor(0, 0, 0);
  gTileColors[1] := RGBToColor(255, 0, 255);
  gTileColors[2] := RGBToColor(255, 255, 0);
  gTileColors[3] := RGBToColor(109, 255, 255);
  gTileColors[4] := RGBToColor(255, 36, 36);
  gTileColors[5] := RGBToColor(0, 255, 0);
  gTileColors[6] := RGBToColor(255, 145, 109);
  gTileColors[7] := RGBToColor(255, 182, 182);
  gTileColors[8] := RGBToColor(145, 109, 182);
  gTextColor := RGBToColor(255, 218, 0);
  Border(gTileColors[0]);
end;
