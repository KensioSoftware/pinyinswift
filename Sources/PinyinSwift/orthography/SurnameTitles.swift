// The port of pinyinjs's src/orthography/surname-titles.ts: the titles that
// follow a surname.

/// The kinship terms a child uses for a parent or a grandparent.
///
/// 王奶奶 is a neighbour called by her surname, but 熊妈妈 is a mother bear, so
/// these terms do not make a name of `storyAnimals`.
let familyTitles: Set<String> = [
    "奶奶",
    "爷爷",
    "爺爺",
    "妈妈",
    "媽媽",
    "爸爸",
]

/// The surname characters that are also an animal a story calls 熊妈妈.
let storyAnimals: Set<String> = ["熊"]

/// The words that say the character before them is a surname.
///
/// Forms of address, kinship terms and job titles, in both scripts, with 某
/// and 氏 (王某, 陈氏) and the 小二 and 麻子 of sayings. 小二 decodes as 小 and
/// 二, so it is matched across two words.
let surnameTitles: Set<String> = Set([
    "先生",
    "小姐",
    "女士",
    "太太",
    "夫人",
    "老师",
    "老師",
    "同学",
    "同學",
    "教授",
    "医生",
    "醫生",
    "大夫",
    "师傅",
    "師傅",
    "经理",
    "經理",
    "主任",
    "老板",
    "老闆",
    "阿姨",
    "叔叔",
    "大爷",
    "大爺",
    "大妈",
    "大媽",
    "大哥",
    "大姐",
    "大娘",
    "大婶",
    "大嬸",
    "大叔",
    "大嫂",
    "嫂子",
    "伯伯",
    "婆婆",
    "小二",
    "麻子",
    "教头",
    "教頭",
    "校长",
    "校長",
    "局长",
    "局長",
    "主席",
    "总统",
    "總統",
    "警官",
    "律师",
    "律師",
    "博士",
    "将军",
    "將軍",
    "同志",
    "会计",
    "會計",
    "厂长",
    "廠長",
    "院长",
    "院長",
    "队长",
    "隊長",
    "科长",
    "科長",
    "处长",
    "處長",
    "总理",
    "總理",
    "工程师",
    "工程師",
    "护士",
    "護士",
    "秘书",
    "秘書",
    "书记",
    "書記",
    "市长",
    "市長",
    "部长",
    "部長",
    "院长",
    "院長",
    "队长",
    "隊長",
    "总理",
    "總理",
    "某",
    "氏",
]).union(familyTitles)

/// The one-character titles written after a surname.
///
/// 吴老 is `Wú lǎo`, 丁兄 `Dīng xiōng` and 张妈 `Zhāng mā`. Each is a word of
/// its own in plenty of other places, so it marks a surname only where it is
/// the word straight after one.
let shortTitles: Set<String> = Set(toCharacters("老兄君公总總妈媽嫂"))
