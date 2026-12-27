extends RefCounted

const STOPS=[-54.,-1160.,-1690.]
const NAMES=["Lindenkai","Westbrück","Weiden"]
const HOMES={"home":-27.,"studio":-1160.,"farm":-1690.}
const ESTATES={"studio":[-1160,-30,0,9,8,"Atelier  8","557a80"],"farm":[-1690,-30,0,9,8,"Apfelhof  3","718457"]}
const CAR=Vector3(-45,.04,-14.45)
const LIMIT=-1760
const TIMES=[0,12,30]
# Preferred gift, personal detail, pastime. Favors belong to the recipient.
const SOCIAL={
"ida":["tulip","Ich sammle gelbe Tulpen für meine Klasse.","I collect yellow tulips for my classroom.","Читать у школы","Самая старая книга Иды хранит первые слова её учеников."],
"leni":["rose","Ich mag Rosen. Meine Oma hat sie gemalt.","I like roses. My grandmother painted them.","Записать рецепт","Лени показала семейный рецепт хлеба с мёдом."],
"tom":["bread","Nach der Arbeit esse ich gern Brot.","I love fresh bread after work.","Вырезать лодочку","Том вырезал крошечный парус и рассказал о первом плавании."],
"mila":["box","Ich brauche eine Kiste für meine Samen.","I need a box for my seeds.","Разобрать семена","Мила подписала конверт с семенами из деревни."],
"ben":["roll","Am Steg esse ich gern ein Brötchen.","I like a roll when I go fishing.","Рассмотреть маяк","Бен показал, как по бликам узнать, что возвращаются рыбаки."],
"pia":["tulip","Tulpen erinnern mich an den Frühling.","Tulips remind me of spring.","Пить чай на террасе","Пия рассказала, почему назвала своё кафе в честь чайки."],
"otto":["stool","Am Hafen fehlt mir ein Hocker.","I could use a stool at the harbour.","Слушать порт","Отто показал старый журнал прибытий и нашёл запись о первом пароме."],
"nika":["fish","Meine Katze liebt Fisch.","My cat loves fish.","Кормить кошку","Ника впервые показала, где за лавкой спит её кошка."],
"finn":["rose","Ich male gern rote Rosen.","I love painting red roses.","Нарисовать открытку","Финн подарил набросок часовой башни Вестбрюка."],
"eve":["box","Ich brauche eine Kiste für die Äpfel.","I need a box for the apples.","Собирать яблоки","Ева научила различать сорта яблок по запаху."],
}
static func zone(x):
	if x < -1420: return 2
	return 1 if x < -600 else 0

static func place(pos):
	if pos.x>=-39: return ""
	if absf(pos.x+1160)<48: return "Вестбрюк"
	if absf(pos.x+1690)<51: return "Вайден"
	if pos.x> -78: return "Западные ворота"
	if pos.x> -325: return "Предместье"
	if pos.x> -693: return "Солёные луга"
	if pos.x> -852: return "Морская дамба"
	if pos.x> -1100: return "Островная дорога"
	return "Мельничный тракт"

const Chart=preload("shore.gd")
# Axis is distance west of the port. Blend successive tangents over 24 metres,
# including the entries into town. The drives, bus and map share this curve.
static func sample(points,u):
	if u<=points[0][0]: return float(points[0][1])
	for i in range(1,points.size()):
		var b=points[i]
		if u>b[0]: continue
		var a=points[i-1]
		return lerpf(a[1],b[1],(u-a[0])/(b[0]-a[0]))
	return float(points.back()[1])

static func road(x):
	var u=-x
	if u<91. or (u>1095. and u<1235.) or u>1640.: return -16.
	return (sample(Chart.ROAD,u-12.)+sample(Chart.ROAD,u-6.)+sample(Chart.ROAD,u)+sample(Chart.ROAD,u+6.)+sample(Chart.ROAD,u+12.))*.2

static func edge(u):
	# Room for the harbour and the market square, narrow at the causeway.
	var coast=sample(Chart.COAST,u)
	var apron=72.*clampf(1.-absf(u-1160.)/117.,0.,1.)
	return road(-u)+maxf(8.7+coast*.77,apron)

static func island(u):
	return 1.-smoothstep(42.,86.,absf(u-769.))

static func inland(u):
	return lerpf(-159.+12.*sin(u*.013),road(-u)-9.,island(u))

static func contains(p:Vector3):
	return (p.x>=-39.5 and p.x<=39.5 and absf(p.z)<=32.5) or (p.x>=LIMIT and p.x< -39. and p.z>=-182. and p.z<=249.)

# Crossings and streets are explicit, not rows of lots. Kirchdorf's triangular
# centre is adapted around the studio and a turning loop leads to the mill.
static func lanes():
	return [
		[Vector2(-83,road(-83)),Vector2(-86,-44),Vector2(-108,-59),Vector2(-147,-56),Vector2(-177,-21),Vector2(-193,road(-193))],
		[Vector2(-357,road(-357)),Vector2(-371,14),Vector2(-429,-5),Vector2(-492,16),Vector2(-526,road(-526))],
		[Vector2(-1094,-16),Vector2(-1110,-54),Vector2(-1144,-87),Vector2(-1178,-80),Vector2(-1198,-52),Vector2(-1206,-16)],
		[Vector2(-1137,-16),Vector2(-1130,-50),Vector2(-1144,-87)],
		[Vector2(-1206,-16),Vector2(-1198,11),Vector2(-1162,26),Vector2(-1129,12),Vector2(-1115,-16)],
		[Vector2(-1450,road(-1450)),Vector2(-1475,-117),Vector2(-1540,-124),Vector2(-1608,-84),Vector2(-1662,-51),Vector2(-1662,-16)],
		[Vector2(-1708,-16),Vector2(-1714,-51),Vector2(-1710,-78),Vector2(-1674,-83),Vector2(-1662,-51)],
		[Vector2(-1708,-16),Vector2(-1703,13),Vector2(-1670,26),Vector2(-1654,10),Vector2(-1658,-16)]]

static func relocate(row,zi):
	if row.is_empty() or row[0]>=-39.: return
	var old=float(row[0])
	if old>=-78:
		if absf(row[zi]+16.)>3.1: row[zi]=-14.3
		return
	if absf(old+330.)<=38 or absf(old+740.)<=43:
		row[0]-=830. if old> -500 else 950.
		# Preserve local room coordinates. Park open-country saves on the verge.
		var centre=-1160. if old> -500 else -1690.
		var at_house=absf(row[0]-centre)<6. and row[zi]>=-34. and row[zi]<=-21.
		if not at_house and absf(row[zi]+16.)>3.1: row[zi]=-14.3
	else:
		row[0]=remap(old,-78.,-292.,-78.,-1122.) if old> -292 else remap(old,-368.,-697.,-1198.,-1647.) if old> -697 else -1726.
		row[zi]=road(row[0])+1.54

static func departure(now,origin,dest):
	var offset=TIMES[origin] if dest>origin else 30-TIMES[origin]
	var first=360+offset
	return first+maxi(0,ceili((now-first)/30.))*30

static func trip(now,origin,dest):
	var depart=departure(now,origin,dest)
	var duration=absi(TIMES[dest]-TIMES[origin])
	var tomorrow=depart+duration>=1320
	if tomorrow: depart=departure(360,origin,dest)
	return [depart,duration,tomorrow]

static func time(t):
	return "%02d∶%02d"%[int(t/60),int(t)%60]
# Notes arrive the morning after an outing, in the chosen target language.
const LETTERS={
	"ida":["Das kleine Buch liegt wieder im Regal. Danke fürs Lesen!","The little book is back on the shelf. Thanks for reading!"],
	"leni":["Heute gibt es wieder Brot mit Honig. Komm vorbei!","I'm making honey bread again today. Come by!"],
	"tom":["Unser Boot ist fertig. Es hat jetzt ein blaues Segel.","Our boat is ready. It has a blue sail now."],
	"mila":["Die ersten Blumen sind da. Sie sind gelb!","The first flowers are here. They're yellow!"],
	"ben":["Heute Abend sehen wir das Licht wieder am Steg.","We can see the light from the pier again tonight."],
	"pia":["Ich habe eine zweite Tasse auf den Tisch gestellt.","I put a second cup on the table."],
	"otto":["Das erste Schiff kommt heute wieder um acht Uhr.","The first boat comes in at eight again today."],
	"nika":["Meine Katze wartet schon vor dem Laden auf dich.","My cat is already waiting for you outside the shop."],
	"finn":["Deine Karte hängt jetzt neben dem Fenster.","Your card is hanging next to the window now."],
	"eve":["Die Äpfel sind reif. Nimm dir morgen drei mit.","The apples are ripe. Take three home tomorrow."]
}
