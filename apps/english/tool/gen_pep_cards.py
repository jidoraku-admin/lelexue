#!/usr/bin/env python3
"""生成 assets/data/pep/cards/unitN.json（EN-T-288）：讲解卡与答错讲解，内容自写，不搬课本原文。
词与句型取自 assets/data/pep/unitN.json；图、音路径由词名推出并核对文件存在。"""
import json, os, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
A = os.path.join(ROOT, 'assets')


def slug(s):
    return re.sub(r"[!?.,']", '', s.lower()).strip().replace(' ', '-')


EX = {
    1: {'hello': 'Hello, Amy!', 'hi': 'Hi, Tom!', 'goodbye': 'Goodbye, Miss Li.', 'bye': 'Bye, Mike!',
        'smile': 'I smile at you.', 'listen': 'I listen to my friend.', 'help': 'I help my friend.', 'share': 'I share my book.'},
    2: {'grandmother': 'This is my grandmother.', 'grandma': 'Hi, Grandma!', 'mother': 'My mother is nice.',
        'mum': 'I love my mum.', 'father': 'This is my father.', 'dad': 'Dad, this is Amy.', 'me': 'Look at me!',
        'grandfather': 'My grandfather is tall.', 'grandpa': 'Hello, Grandpa!', 'sister': 'This is my sister.',
        'uncle': 'This is my uncle.', 'aunt': 'My aunt is kind.', 'cousin': 'This is my cousin.',
        'baby': 'The baby is small.', 'brother': 'This is my brother.', 'friend': 'You are my friend.',
        'this': 'This is my mum.', 'my': 'This is my dad.', 'your': 'Is this your uncle?',
        'that': 'Is that your aunt?', 'big': 'We are a big family.', 'family': 'I love my family.'},
    3: {'dog': 'I have a dog.', 'cat': 'The cat is small.', 'bird': 'The bird can sing.', 'rabbit': 'I like the rabbit.',
        'fish': 'I have a fish.', 'pet': 'Do you have a pet?', 'fox': "It's a fox.", 'panda': 'I like the panda.',
        'elephant': "It's an elephant.", 'monkey': 'The monkey is funny.', 'tiger': "It's a tiger.", 'lion': "It's a lion."},
    4: {'apple': 'I like apples.', 'banana': 'Do you like bananas?', 'grape': 'I like grapes.', 'orange': 'I like oranges.',
        'farm': 'Do you like the farm?', 'air': 'Plants need air.', 'sun': 'Plants need sun.', 'water': 'We can water the flowers.',
        'plant': 'Plants need water.', 'need': 'Plants need air.', 'give': 'Plants give us fruit.',
        'flower': 'We can water the flowers.', 'tree': 'We can plant a tree.', 'grass': 'We can water the grass.'},
    5: {'blue': "It's blue.", 'black': "It's black.", 'white': "It's white.", 'orange': "It's orange.",
        'pink': 'I like pink.', 'purple': 'I like purple.', 'brown': "It's brown.", 'look': 'Look at the bird.',
        'like': 'I like blue.', 'what': 'What colour is it?'},
    6: {'old': 'How old are you?', 'year': "I'm five years old.", 'one': 'One, two, three.', 'two': 'Two apples.',
        'three': 'Three bananas.', 'four': 'Four apples.', 'five': "I'm five years old.", 'six': 'Six bananas.',
        'seven': "It's seven o'clock.", 'eight': 'I have eight yuan.', 'nine': 'Nine apples.', 'ten': "That's ten yuan, please.",
        "o'clock": "It's seven o'clock.", 'cut': 'Let us cut the cake.', 'eat': 'I eat cake.', 'cake': 'Happy birthday! A cake!'},
}

# 句型卡：pattern 与单元数据 knowledgePoints[].pattern 逐条一致。
SENT = {
    1: [('Hello! / Hi! / Goodbye! / Bye!', '见面说 Hello 或 Hi，分别说 Goodbye 或 Bye；Hi 和 Bye 更口语。', ['Hello, Amy!', 'Bye, Tom!']),
        ("What's your name? / I'm ___.", "问名字用 What's your name?，回答把名字放在 I'm 后面。", ["What's your name? — I'm Amy.", "I'm Tom."]),
        ('Nice to meet you. / Nice to meet you, too.', '第一次见面说 Nice to meet you，对方回答时加上 too。', ['Nice to meet you, Amy.', 'Nice to meet you, too.']),
        ('I smile. / I listen. / I help. / I share.', 'I 后面直接接动作词，说自己做的好事。', ['I smile at Tom.', 'I share my pen.'])],
    2: [('This is my ___.', '介绍身边的人：This is my 加家人的称呼。', ['This is my mum.', 'This is my brother.']),
        ('Nice to meet you.', '第一次见面的问候，回答也可以说 Nice to meet you, too.', ['Nice to meet you, Uncle.', 'Nice to meet you, too.']),
        ('Is this your ___? / Is that your ___?', '近处的人用 this，远处的用 that；Is 放在句首就是问句。', ['Is this your sister?', 'Is that your aunt?']),
        ("Yes, it is. / No, it's my ___.", "回答是用 Yes, it is.；不是时纠正说 No, it's my 加词。", ['Yes, it is.', "No, it's my cousin."]),
        ('I have a ___.', 'I have a 后面接自己有的人或物，a 后面是单数。', ['I have a brother.', 'I have a baby cousin.'])],
    3: [("What's this? / It's a ___.", "问是什么动物用 What's this?，回答用 It's a 加动物。", ["What's this? — It's a dog.", "It's a cat."]),
        ("It's an elephant.", '动物名以元音音素开头时，前面用 an 而不是 a。', ["It's an elephant.", "It's a lion."]),
        ('Do you have a pet?', 'Do you have 开头问对方有没有，a 后面接单数名词。', ['Do you have a pet?', 'Do you have a rabbit?']),
        ("Yes, I do. / No, I don't.", "回答有用 Yes, I do.，没有用 No, I don't.，要和 Do 对应。", ['Yes, I do.', "No, I don't."]),
        ('I like ___. / I have a ___.', 'I like 说喜欢什么，I have a 说有什么。', ['I like pandas.', 'I have a fish.'])],
    4: [('Do you like ___?', '问对方喜不喜欢：Do you like 加名词，水果一般用复数。', ['Do you like apples?', 'Do you like bananas?']),
        ("Yes, I do. / No, I don't. I like ___.", "喜欢答 Yes, I do.，不喜欢答 No, I don't.，再用 I like 说喜欢的。", ['Yes, I do.', "No, I don't. I like bananas."]),
        ('How can we help? / We can water the flowers.', '问怎么帮忙用 How can we help?，回答用 We can 加动作。', ['How can we help?', 'We can water the flowers.']),
        ('Plants need air, water and sun.', '说植物需要什么：Plants need 加要的东西。', ['Plants need air.', 'Plants need water and sun.'])],
    5: [('What colour is it?', '问颜色用 What colour is it?。', ['What colour is it?', 'What colour is the bird?']),
        ("It's ___.", "回答把颜色词放在 It's 后面。", ["It's blue.", "It's white."]),
        ('I like ___.', 'I like 后面接喜欢的颜色。', ['I like pink.', 'I like brown.']),
        ('Look at the ___.', 'Look at the 后面接要看的东西。', ['Look at the flower.', 'Look at the bird.'])],
    6: [('How many ___?', '问数量用 How many。', ['How many apples?', 'How many bananas?']),
        ('Two. / I have ten yuan.', '回答数量直接说数字；说有多少钱用 I have 加数字 yuan。', ['Two.', 'I have ten yuan.']),
        ('One, two, three.', '按顺序数数，一个数字词对应一个。', ['One, two, three.', 'Four, five, six.']),
        ('one–ten', '认读 one 到 ten，先听音再看词。', ['One, two.', 'Nine, ten.']),
        ('How old are you? I\'m ___ years old.', '问年龄用 How old are you?，回答用 I am 加岁数 years old。', ['How old are you?', "I'm five years old."]),
        ("That's ten yuan, please. / Here you are.", '店员报价用 That is 加钱数，付钱递东西说 Here you are.', ["That's ten yuan, please.", 'Here you are.']),
        ("It's seven o'clock. / Happy birthday!", "说整点用 It's 加数字 o'clock，生日祝福用 Happy birthday!", ["It's seven o'clock.", 'Happy birthday!'])],
}

# 语法小讲解：(编号, 语法点, 讲解, 映射的句型序号)
GRAM = {
    1: [('g-greet', '打招呼与道别', 'Hello、Hi 用来见面，Goodbye、Bye 用来分别。', 0),
        ('g-name', '问名字与答名字', "What 开头是在问「什么」，答名字放在 I'm 后面。", 1),
        ('g-meet', '初次见面问候', 'Nice to meet you 回答时加 too。', 2),
        ('g-verb', 'I + 动词', 'I 后面直接接动作词，不加别的词。', 3)],
    2: [('g-intro', '介绍家人', 'This is my 后面接一位家人。', 0),
        ('g-this', 'this 与 that', '近处用 this，远处用 that。', 2),
        ('g-yesno', 'Is 开头的问句回答', "用 Yes, it is. 或 No, it's my … 回答。", 3),
        ('g-have', 'I have a ___', 'have 表示拥有，a 后面接单数。', 4)],
    3: [('g-whatsthis', "What's this?", '问是什么，答案要给出具体动物。', 0),
        ('g-an', 'a 与 an', '元音音素开头的词前用 an。', 1),
        ('g-do', 'Do you … ? 的回答', "回答 Yes, I do. 或 No, I don't.，与 Do 对应。", 3),
        ('g-like', 'I like / I have', 'like 说喜欢，have 说拥有。', 4)],
    4: [('g-dyl', 'Do you like ___?', '问喜欢用 Do 开头；水果名一般用复数。', 0),
        ('g-doans', 'Do 问句的回答', "用 Yes, I do. 或 No, I don't. 回答，与 Do 对应。", 1),
        ('g-can', 'We can + 动作', 'can 后面直接接动作词，说我们能做什么。', 2),
        ('g-need', 'Plants need ___', 'need 表示需要，后面接需要的东西。', 3)],
    5: [('g-colour', 'What colour … ?', '问颜色用 What colour。', 0),
        ('g-itis', '颜色回答', "答颜色把词放在 It's 后面。", 1),
        ('g-likec', 'I like + 颜色', 'like 后面直接接颜色词。', 2)],
    6: [('g-howmany', 'How many … ?', '问数量用 How many，后面接复数名词。', 0),
        ('g-ans', '回答数量与钱数', '答数量直接说数字；说钱数用 I have 加数字 yuan。', 1),
        ('g-old', 'How old are you?', "问年龄用 How old，回答 I'm 加岁数 years old。", 4),
        ('g-pay', '付钱与递东西', "店员说 That's … yuan, please.，你递钱说 Here you are.", 5)],
}

# 错因：每单元三组 (规则, 正确用法)：拼写、选词、句子结构。
ERR = {
    1: (('Hello 是 H-e-l-l-o，中间两个 l。', "Hello, I'm Amy."),
        ('问候要看场合：见面用 Hello 或 Hi，分别用 Goodbye 或 Bye。', 'Hi, Amy! … Bye, Amy!'),
        ("问名字用 What's your name?，回答把名字放在 I'm 后面。", "What's your name? — I'm Amy.")),
    2: (('family 的字母顺序是 f-a-m-i-l-y，别漏了 i。', 'This is my family.'),
        ('称呼要对：妈妈 mum，爸爸 dad，近处用 this，远处用 that。', 'Is that your aunt?'),
        ("介绍家人用 This is my + 称呼；回答不是时说 No, it's my …。", 'This is my mum.')),
    3: (('elephant 里 ph 读 f，写成 p-h。', "It's an elephant."),
        ('dog 是狗，cat 是猫，先看清图再选词。', "It's a dog."),
        ("元音开头用 an；回答 Do 开头的问句用 Yes, I do. 或 No, I don't.。", 'Do you have a pet? — Yes, I do.')),
    4: (('banana 有三个 a，grape 末尾有 e。', 'Do you like bananas?'),
        ('air 是空气，sun 是太阳，water 是水，要和意思对应。', 'Plants need air, water and sun.'),
        ("问喜欢用 Do you like；回答用 Yes, I do. 或 No, I don't.；帮忙用 We can。", 'We can water the flowers.')),
    5: (('colour 里有 ou，别写成 color。', 'What colour is it?'),
        ('颜色词要对：blue 蓝，black 黑，white 白。', "It's blue."),
        ("问颜色用 What colour；回答用 It's 加颜色，喜欢用 I like 加颜色。", "It's white.")),
    6: (("o'clock 里有撇号，写成 o'clock。", "It's seven o'clock."),
        ('数字词要和个数对应：one 到 ten 按顺序。', 'One, two, three.'),
        ("问年龄用 How old are you?；回答用 I'm 加岁数 years old；问数量用 How many。", "I'm five years old.")),
}

WHY = {
    'spelling': '你拼的单词少了或错了字母，对照一遍字母顺序。',
    'wordChoice': '你选的词和题目要求对不上，先看清题目。',
    'grammar': '句子里词的顺序或形式不对，对照句型重新排一遍。',
    'meaning': '你选的意思与这个词不一致，再想想它的意思。',
    'listening': '你听到的词和选的不是同一个，可以重听。',
    'other': '答案与题目要求不一致，回到题目找关键词。',
}


def main():
    out = os.path.join(A, 'data/pep/cards')
    os.makedirs(out, exist_ok=True)
    for u in range(1, 7):
        d = json.load(open(os.path.join(A, f'data/pep/unit{u}.json')))
        vocab = []
        for w in d['words']:
            en = w['en']
            img = f'assets/art/pep/words/{slug(en)}.svg'
            au = f'assets/audio/{en}.wav'
            sl = f'assets/audio/slow/{en}.wav'
            assert os.path.exists(os.path.join(ROOT, img)), img
            for p in (au, sl):  # 新词配音由音频工作流补生成，缺文件只提示
                if not os.path.exists(os.path.join(ROOT, p)):
                    print('提示：配音待生成', p)
            vocab.append({'en': en, 'zh': w['zh'], 'example': EX[u][en],
                          'imageAsset': img, 'audioAsset': au, 'slowAudioAsset': sl})
        pats = [k['pattern'] for k in d['knowledgePoints']]
        assert [s[0] for s in SENT[u]] == pats, (u, pats)
        sentences = [{'pattern': p, 'usage': us, 'examples': ex} for p, us, ex in SENT[u]]
        grammar = [{'id': i, 'point': pt, 'explanation': ex, 'patterns': [pats[k]]} for i, pt, ex, k in GRAM[u]]
        (sp, sc), (wd, wc), (gr, gc) = ERR[u]
        pairs = {'spelling': (sp, sc), 'wordChoice': (wd, wc), 'grammar': (gr, gc),
                 'meaning': (wd, wc), 'listening': (sp, sc), 'other': (wd, wc)}
        err = {k: {'rule': r, 'correctUsage': c, 'whyWrong': WHY[k]} for k, (r, c) in pairs.items()}
        doc = {'edition': d['edition'], 'volume': d['volume'], 'unit': d['unit'],
               'authored_by': 'ai', 'validation': 'not_checked',
               'vocab': vocab, 'sentences': sentences, 'grammar': grammar, 'errors': err}
        with open(os.path.join(out, f'unit{u}.json'), 'w') as f:
            json.dump(doc, f, ensure_ascii=False, indent=2)
        print('unit', u, len(vocab))


if __name__ == '__main__':
    main()
