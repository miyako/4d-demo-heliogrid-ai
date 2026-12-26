// All colour tokens in one place. Printed documents never use these.
property name : Text
property dark : Boolean
property c : Object

Class constructor($family : Text; $appearance : Text; $accent : Text)
	var $dark : Boolean
	Case of
		: ($appearance="dark")
			$dark:=True
		: ($appearance="light")
			$dark:=False
		Else
			$dark:=(Get Application color scheme="dark")
	End case
	This.dark:=$dark
	This.c:=This.palette($family; $dark)
	This.name:=This.c.name
	This.c.accent:=This.accentColor($accent; $dark)

Function palette($family : Text; $dark : Boolean) : Object
	Case of
		: ($family="meadow")
			If ($dark)
				return {name: "Forest"; bg: "#0E1A15"; side: "#09120E"; card: "#16261F"; line: "#27402F"; text: "#E8F3EC"; muted: "#8FAA9B"; alt: "#1A2C24"; sel: "#2C4A3A"; good: "#5FD39A"; warn: "#F2C25B"; bad: "#F27D72"; land: "#1D3328"; sea: "#0B1511"}
			End if
			return {name: "Meadow"; bg: "#F1F5EF"; side: "#1F4033"; card: "#FFFFFF"; line: "#D5E0D4"; text: "#14281F"; muted: "#5F7468"; alt: "#F5F9F3"; sel: "#D6EBDD"; good: "#1E8A5A"; warn: "#B87908"; bad: "#C0392F"; land: "#DCE8D5"; sea: "#EEF4F5"}
		: ($family="ember")
			If ($dark)
				return {name: "Ember"; bg: "#1A1310"; side: "#120C0A"; card: "#271D18"; line: "#43312A"; text: "#F7ECE4"; muted: "#B29B8D"; alt: "#2D221C"; sel: "#52372A"; good: "#6FCB8E"; warn: "#F4B95A"; bad: "#FF7B6B"; land: "#38291F"; sea: "#15100E"}
			End if
			return {name: "Sandstone"; bg: "#F7F1EA"; side: "#4A2C1D"; card: "#FFFDFA"; line: "#E6D8C9"; text: "#2F1E14"; muted: "#806A5B"; alt: "#FBF5EE"; sel: "#F4DEC9"; good: "#2F855A"; warn: "#B7700A"; bad: "#BC3B2B"; land: "#EBDCC6"; sea: "#F2F1EE"}
		Else
			If ($dark)
				return {name: "Midnight"; bg: "#0C1322"; side: "#070D1A"; card: "#141E33"; line: "#263451"; text: "#E9EFFB"; muted: "#8D9CBA"; alt: "#18233B"; sel: "#2A3C63"; good: "#4FD1A1"; warn: "#F6C453"; bad: "#FF7A7A"; land: "#1C2A47"; sea: "#0A101D"}
			End if
			return {name: "Daylight"; bg: "#F3F5F9"; side: "#14213D"; card: "#FFFFFF"; line: "#DCE2EC"; text: "#141C2E"; muted: "#63708A"; alt: "#F7F9FC"; sel: "#DCE7FB"; good: "#178A63"; warn: "#B77905"; bad: "#C23B3B"; land: "#E3E9DA"; sea: "#EDF3FA"}
	End case

Function accentColor($accent : Text; $dark : Boolean) : Text
	Case of
		: ($accent="teal")
			return $dark ? "#35C7C1" : "#0E8C86"
		: ($accent="coral")
			return $dark ? "#FF8A65" : "#D9562F"
		: ($accent="violet")
			return $dark ? "#A78BFA" : "#6D4AD1"
		Else
			return $dark ? "#FFB627" : "#E08E00"
	End case

Function rgb($hex : Text) : Integer
	return Formula from string("0x00"+Substring($hex; 2)).call()

// Object names carry their role: bg_, side_, card_, t_ (text), m_ (muted), a_ (accent),
// s_ (text on sidebar), in_ (inputs), lb_ (list boxes), line_.
Function apply()
	ARRAY TEXT($names; 0)
	var $i : Integer
	var $n : Text
	FORM GET OBJECTS($names; Form all pages)
	For ($i; 1; Size of array($names))
		$n:=$names{$i}
		Case of
			: (Position("bg_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.bg); This.rgb(This.c.bg))
			: (Position("side_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.side); This.rgb(This.c.side))
			: (Position("card_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.line); This.rgb(This.c.card))
			: (Position("t_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); Background color none)
			: (Position("m_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.muted); Background color none)
			: (Position("a_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.accent); Background color none)
			: (Position("s_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb("#F4F6FB"); Background color none)
			: (Position("in_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); This.rgb(This.c.card))
			: (Position("lb_"; $n)=1)
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); This.rgb(This.c.card); This.rgb(This.c.alt))
		End case
	End for
