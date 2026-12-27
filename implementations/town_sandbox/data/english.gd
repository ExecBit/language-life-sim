extends RefCounted

const PEOPLE={
"ida":["School","Good morning! I'm Ida. What's your name?","School is free. Tom needs help."],
"leni":["Bakery","Hi! I'm Leni. I have work for you.","Pia runs the café. Ben is by the water."],
"tom":["Workshop","Hello! I'm Tom. I make furniture.","Wood is on the left. The saw is at the back."],
"mila":["Garden","Hi, I'm Mila. I need help.","The roses are red. The tulips are yellow."],
"ben":["Pier","The fish are biting today!","Otto has a market stall for rent at the harbour."],
"pia":["Café","Welcome to the café. Time for coffee!","Nika has lanterns. Her shop is by the canal."],
"otto":["Harbour","Good morning! What can I do for you?","Help two businesses. A stall costs twelve euros."],
"nika":["Shop","Hi, I'm Nika. What do you need?","You can get a lantern for your stall here."],
"finn":["Westbrück","I'm Finn. Welcome to my studio!","The bus stops by the clock tower."],
"eve":["Weiden","Hello, I'm Eve. I look after this orchard.","Look for the apple trees behind the farm."]}
const GOODS={"bread":["loaf of bread","loaves of bread"],"roll":["roll","rolls"],"box":["box","boxes"],
"stool":["stool","stools"],"rose":["rose","roses"],"tulip":["tulip","tulips"],"wood":["wood","wood"],
"flour":["flour","flour"],"dough":["dough","dough"],"cut":["board","boards"],"fish":["fish","fish"],
"stem_r":["red flower","red flowers"],"stem_t":["yellow flower","yellow flowers"],
"red_lantern":["red lantern","red lanterns"],"blue_lantern":["blue lantern","blue lanterns"]}
const NUMBERS=["zero","one","two","three","four","five"]
const VERBS={"leni":"Bake","tom":"Make","mila":"Wrap"}
const PLACES={"home":"Home","school":"School","bakery":"Bakery","garden":"Garden","work":"Workshop","shop":"Shop","cafe":"Café","office":"Office"}
const PATTERNS=[
	"I am … / I'm … / My name is …   ·   представить себя",
	"Do you have …?   ·   есть ли у вас …",
	"Can I help you? / Can you help me?   ·   направление помощи",
	"Who is it for?   ·   уточнить адресата",
	"How many …?   ·   узнать количество",
	"I don't have any …   ·   сообщить о нехватке",
	"I'd like … / Could you give me …?   ·   попросить о чём-то",
	"What time …? / When …?   ·   спросить о времени",
	"at … / not at …   ·   время встречи или исключённый вариант",
	"Yes / No   ·   ответить на последний вопрос",
	"What do you like?   ·   спросить об интересах",
	"Would you like to meet up?   ·   предложить встречу"]
const WORDS={
	"hello":"привет","hi":"привет","welcome":"добро пожаловать","good morning":"доброе утро","goodbye":"до свидания","yes":"да","no":"нет","please":"пожалуйста","thank you":"спасибо","sorry":"извините","again":"снова","repeat":"повторить","I":"я","I'm":"я есть","you":"ты, вы","she":"она","he":"он","we":"мы","they":"они","your":"ваш","my":"мой","me":"мне","us":"нам","them":"им","her":"ей","him":"ему",
	"how":"как","many":"много","how many":"сколько","where":"где","what":"что","who":"кто","when":"когда","why":"почему","name":"имя","time":"время","can":"могу","could":"мог бы","would":"бы","will":"буду","I'll":"я буду","to":"к","for":"для","with":"с","by":"у","at":"в","from":"из","on":"на","before":"до","after":"после","behind":"позади","a":"артикль","the":"артикль","an":"артикль","and":"и","or":"или","not":"не","don't":"отрицание","but":"но","any":"сколько-нибудь","this":"этот","these":"эти","it":"это","there":"там","is":"есть","are":"есть","am":"есть","do":"делать","have":"иметь","need":"нуждаться","want":"хотеть","get":"получить","ask":"спросить","tell":"сказать","give":"дать","like":"нравиться","would like":"хотелось бы",
	"help":"помощь","work":"работа","job":"работа","order":"заказ","task":"задача","take":"взять","accept":"принять","turn down":"отказаться","deliver":"доставить","bring":"принести","bake":"печь","make":"изготовить","wrap":"упаковать","buy":"купить","sell":"продать","rent":"арендовать","pay":"платить","cost":"стоить","euros":"евро","market":"рынок","stall":"прилавок","appointment":"встреча","meet":"встретиться","come":"прийти","today":"сегодня","tomorrow":"завтра","later":"позднее","o'clock":"часов","show":"показать","display":"витрина","first":"первый","only":"только","free":"свободный, бесплатный","right":"справа","left":"слева","back":"сзади","morning":"утро","evening":"вечер","home":"дом","school":"школа","shop":"магазин","bakery":"пекарня","workshop":"мастерская","garden":"сад","harbour":"порт","pier":"пристань","canal":"канал","farm":"ферма","orchard":"фруктовый сад","bus":"автобус","stop":"остановка","coffee":"кофе","tea":"чай","cake":"пирог","water":"вода",
	"bread":"хлеб","loaf":"буханка","loaves":"буханки","of":"из","roll":"булочка","rolls":"булочки","flour":"мука","dough":"тесто","wood":"доски","board":"доска","box":"ящик","boxes":"ящики","stool":"табурет","stools":"табуреты","rose":"роза","roses":"розы","tulip":"тюльпан","tulips":"тюльпаны","fish":"рыба","flowers":"цветы","lantern":"фонарь","red":"красный","blue":"синий","yellow":"жёлтый","one":"один","two":"два","three":"три","four":"четыре","five":"пять","six":"шесть","seven":"семь","eight":"восемь","nine":"девять","ten":"десять","eleven":"одиннадцать","twelve":"двенадцать","Ida":"Ида","Leni":"Лени","Tom":"Том","Pia":"Пия","Otto":"Отто","Ben":"Бен","Mila":"Мила","Nika":"Ника","Finn":"Финн","Eve":"Ева"}
static func suggestions(q):
	var result=[]
	for word in WORDS:
		if word.to_lower().begins_with(q.to_lower()) or WORDS[word].contains(q.to_lower()): result.append(word)
	return result

const UNITS=[
	["Знакомство","Имя можно назвать после I'm или My name is. Вопрос о чужом имени начинается с What.","I'm Eva.   /   What's your name?",
	[["Кто представился?  I'm Juri.","Juri","Jan"],["Спросите имя.","What's your name?","My name is Max."],["Где приветствие?","Hello!","Goodbye!"]],"Представьтесь соседу, затем в порту."],
	["Кто помогает","I обозначает говорящего, you — собеседника. После can ставьте глагол без to.","Can you help me?   /   I can help you.",
	[["Предложите помощь.","Can I help you?","Can you help me?"],["Попросите помощи.","Can you help me?","I can help you."],["What's your job? О чём речь?","О работе","Об имени"]],"Предложите помощь в мастерской."],
	["Поставка","For указывает получателя. How many спрашивает о количестве. Множественное число box — boxes, loaf — loaves.","Two boxes for Elsa.   /   Who is this for?",
	[["Three roses for Leo. Кому?","Leo","Elsa"],["One loaf of bread. Сколько?","1","2"],["Уточните число.","How many?","Who for?"]],"Сверьте количество и адресата у мастера."],
	["Нехватка","I have означает наличие. В отрицании добавьте don't перед have.","I have bread but I don't have any wood.",
	[["Чего нет в примере?","wood","bread"],["Нет рыбы.","I don't have any fish.","I have fish."],["Откажитесь прийти.","I won't come.","I'll come."]],"Расскажите мастеру о нехватке."],
	["Просьба и цвет","I'd like — вежливая просьба, I have — сообщение. Цвет идёт перед предметом.","Could you give me a red box?",
	[["A yellow flower. Какой цвет?","Жёлтый","Красный"],["Попросите хлеб.","I'd like some bread.","I have some bread."],["Выберите синий.","blue","red"]],"Попросите нужную вещь у Ники."],
	["Договориться о времени","When или What time задаёт вопрос. Для часа нужен предлог at. Not исключает время.","Meet me at 14:00, not at 16:00.",
	[["Когда встреча в примере?","14","16"],["Пообещайте прийти.","I'll come at 7.","When do I come?"],["Not at 13:00. Come at 15:00.","15","13"]],"Уточните у Отто время, предложите час и подтвердите договорённость."]]

const REPLIES={
 " für ": " for ",
 "Willst du mir helfen?": "Do you want to help me?",
 "Welche Laterne möchtest du? Rot oder blau?": "Which lantern would you like? Red or blue?",
 "Um wie viel Uhr?": "What time?",
 "Bitte nur eine Sache. Was möchtest du?": "One thing at a time, please. What would you like?",
 "Was genau meinst du? Bitte sag es noch einmal.": "What do you mean? Please say it again.",
 "Welche Frage meinst du?": "Which question are you answering?",
 "Gut. Was möchtest du?": "OK. What would you like?",
 "Wie heißt du?": "What's your name?",
 "In Ordnung. Dann nicht.": "OK, then let's leave it.",
 "Zeig mir bitte die Sachen.": "Show me the goods, please.",
 "Du brauchst Hilfe? Frag Ida in der Schule.": "Need help? Ask Ida at school.",
 "Suchst du Arbeit?": "Are you looking for work?",
 "Nimmst du den Auftrag an?": "Will you take the order?",
 "Willst du absagen?": "Would you like to cancel?",
 "Möchtest du einen Stand?": "Do you want a stall?",
 "Meinst du %s Uhr?": "Do you mean %s:00?",
 "Möchtest du ": "Would you like ",
 " von mir?": " from me?",
 "Heißt du ": "Is your name ",
 "Fehlt dir etwas?": "Are you missing something?",
 "Das kann ich hier nicht machen.": "I can't do that here.",
 "Wem möchtest du helfen?": "Who would you like to help?",
 "Hallo%s! %s": "Hello%s! %s",
 "Gut, %s. Wir brauchen noch einen Termin.": "All right, %s. We still need to agree on a time.",
 "Freut mich, %s!": "Nice to meet you, %s!",
 "Gern geschehen!": "You're welcome!",
 "Bis bald!": "See you soon!",
 "%s Du bekommst %d Euro.": "%s I'll pay you %d euros.",
 "Das stimmt nicht. ": "That's not right. ",
 "Abgemacht! ": "It's a deal! ",
 "Kein Problem. Komm später wieder!": "No problem. Come back later!",
 "Gut. ": "All right. ",
 "Was fehlt dir genau?": "What do you need?",
 "Deine Tasche ist voll.": "Your bag is full.",
 "Hier ist ": "Here is some ",
 "Ein Stand für dich! Wie heißt du?": "A stall for you! What's your name?",
 "Das geht nicht. ": "That won't work. ",
 "Gut, du hast schon eine Laterne.": "You already have a lantern.",
 "Gut, danke.": "All right, thanks.",
 "Frag zuerst Otto am Hafen.": "Ask Otto at the harbour first.",
 "Die Laterne ist nur für dich.": "The lantern is only for you.",
 "Nur eine Laterne pro Farbe.": "Only one lantern of each colour.",
 "Du hast schon eine.": "You already have one.",
 "Hier ist die ": "Here is the ",
 "Bitte noch einmal.": "Please say that again.",
 "Nicht um %d Uhr. Komm um %d Uhr zum Stand.": "Not at %d:00. Come to the stall at %d:00.",
 "Um %d Uhr am Stand. Hol bei Nika eine %s. Bring zwölf Euro mit.": "At %d:00 at the stall. Get a %s from Nika. Bring twelve euros.",
 " Machst du das?": " Can you do that?",
 "Willst du den Auftrag wirklich absagen?": "Do you really want to cancel the order?",
 "Also um %d Uhr. Einverstanden?": "So, at %d:00. Do you agree?",
 "Die Menge stimmt nicht.": "That's the wrong amount.",
 "Danke für die Lieferung!": "Thanks for the delivery!",
 "Danke! +%d €": "Thanks! +%d €",
 "Danke für deine Arbeit!": "Thank you for your work!",
 "Das ist nicht für mich.": "That's not for me.",
 "Die Farbe stimmt nicht.": "That's the wrong colour.",
 "Zum Start: %s %s. Zeig uns %s oder %s!": "For the opening: %s %s. Show us %s or %s!",
 "Herzlichen Glückwunsch, %s! Heute beginnt der Markt.": "Congratulations, %s! The market opens today."
}
