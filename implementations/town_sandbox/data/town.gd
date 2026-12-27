extends RefCounted

# Name, role, place, opens, closes, greeting, tip, model profile, accent
const PEOPLE := {
	"ida":["Ida","Преподаватель","Schule",7,20,"Guten Tag! Ich bin Ida. Wie heißt du?","Die Schule ist kostenlos. Tom braucht Hilfe.","A","4267ad"],
	"leni":["Leni","Пекарь","Bäckerei",7,17,"Moin! Ich bin Leni. Hier gibt es Arbeit.","Pia ist am Café. Ben ist am Wasser.","HairSample_Female","bf553f"],
	"tom":["Tom","Столяр","Werkstatt",8,19,"Hallo! Ich bin Tom. Ich baue Möbel.","Holz ist links. Die Säge ist hinten.","HairSample_Male","916237"],
	"mila":["Mila","Садовница","Garten",7,18,"Hallo! Ich bin Mila. Ich brauche Hilfe.","Die Rosen sind rot. Die Tulpen sind gelb.","Victoria_Rubin","bf6485"],
	"ben":["Ben","Рыбак","Steg",6,15,"Moin! Der Fisch beißt heute gut.","Otto ist am Hafen. Er hat einen Stand frei.","C","286b8d"],
	"pia":["Pia","Хозяйка кафе","Café",9,21,"Willkommen! Ich bin Pia. Zeit für Kaffee!","Nika hat Laternen. Ihr Laden ist am Kanal.","Sendagaya_Shino","37867b"],
	"otto":["Otto","Смотритель порта","Hafen",8,21,"Guten Tag. Ich bin Otto. Was möchtest du?","Hilf zwei Betrieben. Der Stand kostet zwölf Euro.","Sakurada_Fumiriya","425479"],
	"nika":["Nika","Лавочница","Laden",8,21,"Hallo! Ich bin Nika. Was brauchst du?","Bei mir bekommst du eine Laterne für deinen Stand.","b","a14b39"],
	"finn":["Finn","Художник","Westbrück",9,18,"Hallo! Ich bin Finn. Willkommen im Atelier!","Der Bus hält am Uhrturm.","Sendagaya_Shibu","376a75"],
	"eve":["Eve","Фермер","Weiden",6,16,"Hallo, ich bin Eve. Das ist mein Apfelhof.","Hinter dem Haus sind die Apfelbäume.","Vita","658851"],
}
const GOODS := {
	"bread":["Brot","Brote","хлеб"],"roll":["Brötchen","Brötchen","булочка"],
	"box":["Kiste","Kisten","ящик"],"stool":["Hocker","Hocker","табурет"],
	"rose":["Rose","Rosen","роза"],"tulip":["Tulpe","Tulpen","тюльпан"],
	"wood":["Holz","Holz","доски"],"flour":["Mehl","Mehl","мука"],
	"dough":["Teig","Teig","тесто"],"cut":["Brett","Bretter","деталь"],
	"red_lantern":["rote Laterne","rote Laternen","красный фонарь"],
	"blue_lantern":["blaue Laterne","blaue Laternen","синий фонарь"],
	"fish":["Fisch","Fische","рыба"],"stem_r":["rote Blume","rote Blumen","срез розы"],"stem_t":["gelbe Blume","gelbe Blumen","срез тюльпана"]
}
# Two independent dimensions vary each delivery, including on repeat visits.
const TRADES := {
	"leni":[["bread","roll"],["pia","ben"],"Backe","flour"],
	"tom":[["box","stool"],["mila","ida"],"Baue","wood"],
	"mila":[["rose","tulip"],["nika","otto"],"Binde","none"]
}
const NUMBERS := ["null","ein","zwei","drei","vier","fünf"]
const LABEL := {
	"personal":"Узнать об интересах","invite":"Предложить встречу","greet":"Поздороваться","name":"Представиться","ask_work":"Спросить о работе",
	"offer":"Предложить помощь","ask_who":"Уточнить адресата","ask_what":"Уточнить, что нужно",
	"ask_count":"Уточнить количество","ask_time":"Спросить о времени","ask_place":"Попросить совет",
	"repeat":"Попросить повторить","yes":"Согласиться","no":"Отказаться","decline":"Отказаться от заказа",
	"commit":"Взять заказ","want_stand":"Попросить место на рынке","set_time":"Договориться о времени",
	"lack":"Сообщить о нехватке","request":"Попросить предмет","thanks":"Поблагодарить","bye":"Попрощаться",
	"help":"Попросить помощи","have":"Сообщить о наличии","claim_delivery":"Рассказать о доставке"
}
# The same rows drive the visible menu, the resolver and the F2 inspector.
const JOB := [
	["start","ask_work","brief"],["start","offer","brief"],
	["brief","ask_who","terms"],["brief","decline","start"],
	["terms","ask_who","terms"],["terms","commit","active"],
	["terms","decline","start"],["active","decline","release"],
	["active","handover","paid"],["paid","ask_work","brief"],["paid","offer","brief"]
]
const STAND := [
	["start","want_stand","sign"],["sign","name","hour"],
	["hour","ask_time","date"],["date","ask_time","date"],["date","set_time","confirm"],
	["confirm","yes","permit"],["confirm","no","date"],["permit","install","stock"],["stock","display","open"]
]
const LAMP := [["start","request","issued"],["issued","request","issued"],["*","have","="]]
const COMMON := ["greet","name","ask_place","repeat","thanks","bye","personal","invite"]

static func edges(id:String) -> Array:
	var rows := [["*","reject_goods","="]]
	if TRADES.has(id): rows.append_array(JOB)
	if id == "otto": rows.append_array(STAND)
	if id == "nika": rows.append_array(LAMP)
	for act in COMMON: rows.append(["*",act,"="])
	if TRADES.has(id):
		for step in ["brief","terms","active"]:
			for act in ["ask_what","ask_count","ask_work"]: rows.append([step,act,"="])
		rows.append(["active","ask_who","="])
		if id != "mila": rows.append(["active","lack","="])
		rows.append(["terms","yes","active"])
		rows.append(["terms","no","start"])
		rows.append(["release","yes","start"])
		rows.append(["release","no","active"])
	if id == "otto": rows.append(["permit","ask_time","="])
	return rows

static func order(id:String, index:int) -> Dictionary:
	var spec: Array = TRADES[id]
	var slot := int(TRADES.keys().find(id))
	return {"item":spec[0][(index+slot)%2],"to":spec[1][(index+slot+int(index/2))%2],
		"qty":1+(index+slot+1)%3,"price":7+slot,"serial":index}

static func phrase(order_data:Dictionary) -> String:
	var qty := int(order_data.qty)
	var noun: Array = GOODS[order_data.item]
	var count: String = NUMBERS[qty]
	if qty == 1 and order_data.item in ["box","rose","tulip"]: count="eine"
	return count+" "+noun[0 if qty==1 else 1]
