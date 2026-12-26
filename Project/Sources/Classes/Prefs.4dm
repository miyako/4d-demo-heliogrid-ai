// User preferences live in the user's folder, never in the business data.
property file : 4D.File
property current : Object

Class constructor($file : 4D.File)
	Case of
		: ($file#Null)
			This.file:=$file
		: ((Storage.paths#Null) && (Storage.paths.prefs#Null))
			This.file:=File(Storage.paths.prefs)  // evidence runs never touch the real preferences
		Else
			This.file:=Folder(fk user preferences folder).folder("HelioGrid").file("preferences.json")
	End case
	This.load()

Function defaults() : Object
	return {family: "solar"; appearance: "system"; accent: "amber"; density: "comfortable"; landing: 1; savedSearches: []; history: []; recent: []; showForecast: True; tourSeen: False}

Function load()
	var $stored : Object
	var $k : Text
	This.current:=This.defaults()
	If (This.file.exists)
		Try
			$stored:=JSON Parse(This.file.getText(); Is object)
			For each ($k; $stored)
				This.current[$k]:=$stored[$k]
			End for each
		Catch
			// a damaged preference file must never block the application
			This.current:=This.defaults()
		End try
	End if

Function save()
	This.file.parent.create()
	This.file.setText(JSON Stringify(This.current; *))

Function set($key : Text; $value : Variant)
	This.current[$key]:=$value
	This.save()

Function remember($listName : Text; $item : Object; $max : Integer)
	var $list; $kept : Collection
	var $o : Object
	$list:=This.current[$listName]
	$kept:=[$item]
	For each ($o; $list)
		If (($o.label#$item.label) && ($kept.length<$max))
			$kept.push($o)
		End if
	End for each
	This.current[$listName]:=$kept
	This.save()
