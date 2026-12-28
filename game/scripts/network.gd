extends RefCounted
# Label, urban alignment, intercity, coast, inbound
const ROADS=[
	["Uttara  ›  Abdullahpur  ›  Tongi  ›  Gazipur","north",false,false,false],
	["Gazipur  ›  Tongi  ›  Abdullahpur  ›  Uttara","north-back",false,false,false],
	["Uttara  ›  Airport  ›  Banani  ›  Farmgate","airport",false,false,false],
	["Farmgate  ›  Mohakhali  ›  Airport  ›  Uttara","airport-back",false,false,false],
	["Gabtoli  ›  Savar  ›  Nabinagar","savar",false,false,false],
	["Nabinagar  ›  Savar  ›  Gabtoli","savar-back",false,false,false],
	["Mirpur 10  ›  Gulistan  ›  Jatrabari","dhaka",false,false,false],
	["Dhaka  ›  Cox’s Bazar  ›  Inani","dhaka",true,true,false],
	["Cox’s Bazar  ›  Dhaka","dhaka",true,true,true],
	["Dhaka  ›  Chapai Nawabganj","dhaka",true,false,false],
	["Chapai Nawabganj  ›  Dhaka","dhaka",true,false,true]
]

static func prefix(slot:int,free_drive:bool)->String:
	if slot==0 and not free_drive:return "user://trip"
	return "user://driver_%d_%s_"%[slot,"free" if free_drive else "trip"]

static func valid(key:String)->bool:
	for item in ROADS:
		if item[1]==key:return true
	return false
