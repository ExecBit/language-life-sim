extends RefCounted

const STOPS=[-54.,-330.,-740.]
const NAMES=["Lindenkai","Westbrück","Weiden"]
const HOMES={"home":-27.,"studio":-330.,"farm":-740.}
const ESTATES={"studio":[-330,-30,0,9,8,"Atelier  8","557a80"],"farm":[-740,-30,0,9,8,"Apfelhof  3","718457"]}
const CAR=Vector3(-45,.04,-14.45)
const LIMIT=-796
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
	if x < -550: return 2
	return 1 if x < -192 else 0

static func place(pos):
	if pos.x>=-39: return ""
	if absf(pos.x+330)<48: return "Вестбрюк"
	if absf(pos.x+740)<51: return "Вайден"
	return "Западное шоссе" if pos.x < -72 else "Западные ворота"

static func road(x):
	for section in [[-93.,-287.,16.],[-378.,-688.,-27.]]:
		if x<section[0] and x>section[1]:
			var u=(x-section[0])/(section[1]-section[0])
			return -16.+section[2]*pow(sin(u*PI),2)
	return -16.

static func contains(p:Vector3):
	return (p.x>=-39.5 and p.x<=39.5 and absf(p.z)<=32.5) or (p.x>=LIMIT and p.x< -39. and p.z>=-75. and p.z<=43.)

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
