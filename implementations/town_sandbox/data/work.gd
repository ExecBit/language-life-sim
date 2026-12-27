extends RefCounted
# Name, price on the board, table setting
const CAFE=[["Kaffee",1,"cup-coffee"],["Kuchen",3,"cake"],["Tee",2,"mug"]]
const TITLES={
	"bed":"Отдохнуть","bench":"Скамейка","rest":"Терраса","coffee":"Café Möwe",
	"store":"Сундук","decor":"Украсить дом","lessons":"Занятия с Идой",
	"flour":"Взять муку","mix":"Замесить тесто","oven":"Печь","wood":"Взять доски",
	"saw":"Распилить доску","join":"Верстак","stem_r":"Срезать розу","stem_t":"Срезать тюльпан",
	"bind":"Связать цветы","fish":"Рыбалка с Беном","shelf":"Продать товар","stall":"Моя лавка"
}
const HOSTS={"lessons":"ida","coffee":"pia","fish":"ben","shelf":"nika"}
const RECIPES={
	"flour":[["","flour"]],"wood":[["","wood"]],"stem_r":[["","stem_r"]],"stem_t":[["","stem_t"]],
	"mix":[["flour","dough"]],"oven":[["dough","bread"],["dough","roll"]],
	"saw":[["wood","cut"]],"join":[["cut","box"],["cut","stool"]],
	"bind":[["stem_r","rose"],["stem_t","tulip"]]
}
const TRADEABLE=["bread","roll","box","stool","rose","tulip","fish"]
const TIPS={
	"flour":"Мука → тесто → печь. За каждую порцию получается одно изделие.",
	"wood":"Доски → пила → верстак. Соберите мебель из готовых деталей.",
	"stem_r":"Упакуйте цветы за садовым столом Binden.",
	"stem_t":"Упакуйте цветы за садовым столом Binden."
}
