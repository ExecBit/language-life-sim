extends RefCounted
# Form, demonstration, independent contrasts (correct choice first), transfer.
const UNITS=[
	["Первый контакт","Hallo — привет. Ich bin … или Ich heiße … — меня зовут. В вопросе Wie heißt du? глагол перед du.",
	"Ich heiße Eva.   /   Ich bin Jan.   /   Guten Tag!",
	[["Кто представился?  Ich bin Juri.","Juri","Jan"],["Выберите вопрос об имени.","Wie heißt du?","Ich heiße Max."],["Где приветствие?","Moin!","Bis bald!"]],
	"Представьтесь соседу. Позже имя понадобится в порту."],
	["Кто помогает","Спросить о вещи можно через Hast du …? (есть ли у тебя). В вопросе с kann глагол helfen уходит в конец. Mir — мне, dir — тебе.",
	"Hast du Zeit?   /   Ich helfe dir.   /   Hilfst du mir?",
	[["Кому поможет говорящий?  Ich kann dir helfen.","Собеседнику","Себе"],["Вы просите о помощи.","Kannst du mir helfen?","Kann ich dir helfen?"],["Вы предлагаете помощь.","Kann ich dir helfen?","Hilfst du mir?"]],
	"У мастера спросите о работе или предложите свои услуги."],
	["Сколько и кому","Wie viele …? спрашивает о числе. Für — для, wen — кого. Для предмета используйте Was? После Ja принимаете текущее предложение, Nein отклоняет его.",
	"Für wen ist der Fisch?   /   Zwei Blumen für Elsa.   /   Wie viele Fische?",
	[["Drei Blumen für Jan. Кому?","Jan","Elsa"],["Ein Fisch für Eva. Сколько?","1","2"],["Уточните человека.","Für wen?","Wie viele?"],["Вы согласны.","Ja","Nein"]],
	"Уточните у мастера адресата. Запомните число и передайте именно столько."],
	["Нехватка","Ich habe … — у меня есть. Kein перед существительным отрицает наличие. Для женского рода или множества — keine. Nicht отрицает действие.",
	"Ich habe kein Brot.   /   Ich habe keine Blumen.   /   Ich komme nicht.",
	[["Нет рыбы.","Ich habe keinen Fisch.","Ich habe einen Fisch."],["Что отсутствует?  Ich habe Brot, aber kein Holz.","Holz","Brot"],["Откажитесь прийти.","Ich komme nicht.","Ich komme."]],
	"Если не хватает материала, скажите мастеру, чего нет."],
	["Просьба и цвет","Ich möchte … означает «мне хотелось бы». Просьба с Gib mir bitte … — дай мне, пожалуйста. После eine цвет заканчивается на -e, после einen на -en.",
	"Ich möchte einen Fisch.   /   Gib mir bitte eine gelbe Blume.   /   Eine blaue Kiste, bitte.",
	[["Eine rote Kiste. Какой цвет?","Красный","Синий"],["Попросите цветок.","Ich möchte eine Blume.","Ich habe eine Blume."],["Выберите синий.","blau","gelb"]],
	"Договоритесь о месте на рынке. В магазине укажите цвет предмета."],
	["Назначить встречу","Wann? — когда. Для часа используйте um … Uhr. В Ich komme … сначала кто, затем действие. Отрицание перед временем исключает этот вариант.",
	"Wann beginnt der Kurs?   /   Um 9 Uhr.   /   Ich komme um elf Uhr.",
	[["Nicht um zehn. Um zwölf Uhr. Когда приходить?","12","10"],["Вы обещаете прийти к семи.","Ich komme um 7 Uhr.","Wann kommst du?"],["Nicht um 13 Uhr. Komm um 15 Uhr.","15","13"]],
	"Уточните время у Отто, предложите подходящий час и подтвердите договорённость."]
]
