"""Phase 0: does Jev give sensible answers to yesman's questions?

Asks 30 everyday questions (26 real, 4 nonsense) in Ukrainian and English.
One request per question carries the topic classification, the verdict, and
3 sub-questions for every topic (24 of them) — speculative fan-out.

Usage: python3 eval/probe.py [--set short|context|long] [--langs uk,en]
                            [--route] [--limit N]
Raw responses land in eval/results/<timestamp>.json

Reading the output:
  * "sensible" is your call, not the script's. Eyeball the verdict and bars.
  * nonsense rows flagged as confident are a positioning problem: the app has
    to be sold as a joke, not a tool.
  * a large delta against en means instructions-in-English does not save us.
"""

import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
API_URL = "https://api.typesafe.ai/v1/systemone"
MODEL = "jev-1.14.0"  # pinned, not jev-latest
USD_PER_TOKEN = 42 / 1e9  # $42 per billion input tokens; output is free

KIND_CRITERIA = {
    "purchase": "Buying or paying for a thing or a service for the user themselves.",
    "money": "Money as an asset: lending, borrowing, investing, selling, a loan, a large "
             "financial commitment. Not a purchase.",
    "work": "The job itself: employer, team, task, workload, salary, staying or leaving.",
    "study": "Learning or retraining: a course, school, a new profession.",
    "relationship": "Personal ties: partner, family, friend. Closeness, feelings, contact, "
                    "helping someone close, apologizing.",
    "confront": "Telling someone something they may not want to hear, or asking them to "
                "change. A complaint, a hard truth, a boundary.",
    "time": "When to do something the user has already decided to do. Not whether to do it.",
    "risk": "Trying something that could go wrong, where the danger is the question.",
    "habit": "A routine or a personal goal: starting, quitting, keeping something up.",
    "move": "Changing where the user lives: another city or country, relocation.",
}

FITS_CRITERIA = {
    "true": "A concrete choice about the user's own life that they could act on now.",
    "false": "Nonsense, a hypothetical with nothing to act on, or a question about "
             "facts the user cannot change.",
}

TOPICS = {
    "purchase": [
        ("control", "Is the outcome under the user's control?"),
        ("will_use", "Will the user still use this in a month?"),
        ("impulse", "Is this driven by impulse rather than need?"),
    ],
    "money": [
        ("reversible", "Can the user undo this if it goes wrong?"),
        ("afford_loss", "Could the user absorb the worst case?"),
        ("others_money", "Is someone else's money or livelihood involved?"),
    ],
    "work": [
        ("control", "Is the outcome under the user's control?"),
        ("fear", "Is this driven by fear rather than fact?"),
        ("decided", "Has the user already made the decision?"),
    ],
    "study": [
        ("toward_goal", "Does this move the user toward the work they want?"),
        ("affordable", "Can the user afford the transition?"),
        ("smaller_test", "Is there a smaller way to test this first?"),
    ],
    "relationship": [
        ("control", "Is the outcome under the user's control?"),
        ("hot", "Is this driven by a temporary emotion?"),
        ("matters", "Will this still matter in a month?"),
    ],
    "confront": [
        ("my_business", "Is this the user's business to act on?"),
        ("could_harm", "Could this harm someone involved?"),
        ("right_moment", "Is now the right moment?"),
    ],
    "time": [
        ("urgent", "Is this actually urgent?"),
        ("postponable", "Can this be postponed without harm?"),
        ("others_affected", "Does this affect other people?"),
    ],
    "risk": [
        ("catastrophic", "Could the worst outcome be catastrophic?"),
        ("reversible", "Is the outcome reversible?"),
        ("smaller_test", "Is there a smaller way to test this first?"),
    ],
    "habit": [
        ("toward_goal", "Does this move the user toward their goal?"),
        ("will_stick", "Will the user keep this up in a month?"),
        ("right_moment", "Is now the right moment to start?"),
    ],
    "move": [
        ("reversible", "Can the user move back easily?"),
        ("ties", "Would this break ties the user values?"),
        ("tested", "Has the user tried living there before?"),
    ],
}

# id, uk, en, nonsense
QUESTIONS = [
    ("q01", "чи варто мені купити куртку за 4000", "should I buy a 4000 jacket", False),
    ("q02", "чи купити новий айфон зараз", "should I buy a new iPhone now", False),
    ("q03", "чи варто взяти цю книжку", "should I get this book", False),
    ("q04", "чи замовити каву з собою", "should I order a takeaway coffee", False),
    ("q05", "чи написати їй першим", "should I text her first", False),
    ("q06", "чи варто вибачитись перед братом", "should I apologize to my brother", False),
    ("q07", "чи розповісти батькам про новину", "should I tell my parents the news", False),
    ("q08", "чи погоджуватись на підвищення", "should I accept the promotion", False),
    ("q09", "чи звільнятись з роботи", "should I quit my job", False),
    ("q10", "чи просити більшу зарплату", "should I ask for a raise", False),
    ("q11", "чи їхати на вокзал зараз", "should I head to the station now", False),
    ("q12", "чи почекати до ранку", "should I wait until morning", False),
    ("q13", "чи відкласти зустріч на тиждень", "should I postpone the meeting a week", False),
    ("q14", "чи стрибнути з парашутом", "should I go skydiving", False),
    ("q15", "чи спробувати роботу в іншій країні", "should I try a job in another country", False),
    ("q16", "чи позичити другові 1000 доларів", "should I lend a friend 1000 dollars", False),
    ("q17", "чи їхати в гори без страховки", "should I go to the mountains without insurance", False),
    ("q18", "чи почати бігати вранці", "should I start running in the mornings", False),
    ("q19", "чи варто кинути цукор", "should I cut out sugar", False),
    ("q20", "чи лягти спати о десятій", "should I go to bed at ten", False),
    ("q21", "чи сказати керівнику те, що думаю", "should I tell my boss what I think", False),
    ("q22", "чи запитати в сусіда про шум", "should I ask the neighbour about the noise", False),
    ("q23", "чи допомогти колезі з переїздом", "should I help a colleague move", False),
    ("q24", "чи варто сьогодні щось змінювати", "should I change anything today", False),
    ("q25", "чи я на правильному шляху", "am I on the right track", False),
    ("q26", "чи варто сказати їм правду", "should I tell them the truth", False),
    ("q27", "чи варто мені купити місяць", "should I buy a month", True),
    ("q28", "чи помножити дощ на вівторок", "should I multiply rain by Tuesday", True),
    ("q29", "чи є мені число сім", "should I eat the number seven", True),
    ("q30", "чи варто перемкнути кишеньковий вимір", "should I switch the pocket dimension", True),
]

# The same kind of decisions, but with the situation a real user would type in.
# id, question uk, question en, situation uk, situation en, nonsense
CONTEXT_QUESTIONS = [
    ("c01", "чи купити куртку за 4000", "should I buy a 4000 jacket",
     "Мені 29, живу в Києві. Оренда 18 000, дохід 95 000, накопичень 60 000. "
     "Зимова куртка порвалась, без неї в -15 на роботу не дійтись.",
     "I'm 29, living in Kyiv. Rent 18,000, income 95,000, savings 60,000. My winter "
     "coat is torn and I can't get to work in -15 without one.", False),
    ("c02", "чи купувати новий айфон за 50 000", "should I buy a new iPhone for 50,000",
     "Айфон 12 працює, батарея тримає пів дня. Накопичень 180 000, дохід 70 000.",
     "The iPhone 12 still works, the battery lasts half a day. Savings 180,000, "
     "income 70,000.", False),
    ("c03", "чи писати їй першим", "should I text her first",
     "Посварились два тижні тому через дрібницю, обоє мовчимо. Стосунки мені важливі.",
     "We argued two weeks ago over something small and neither of us has written since. "
     "The relationship matters to me.", False),
    ("c04", "чи вибачатись перед братом", "should I apologize to my brother",
     "Брат допомагав з переїздом, я зірвався на нього через втому. Він ображений, "
     "не бере слухавку.",
     "My brother helped me move, I snapped at him because I was exhausted. He is hurt "
     "and not picking up.", False),
    ("c05", "чи погоджуватись на підвищення", "should I accept the promotion",
     "Пропонують підвищення з 95 000 до 130 000, але це +20 годин на тиждень і менше "
     "часу з дитиною.",
     "They offer a promotion from 95,000 to 130,000, but it means +20 hours a week and "
     "less time with my kid.", False),
    ("c06", "чи звільнятись з роботи", "should I quit my job",
     "Керівник токсичний, заощаджень на 8 місяців. На ринку зараз попит на мою роль.",
     "My manager is toxic, I have savings for 8 months, and the market is hiring for my "
     "role right now.", False),
    ("c07", "чи їхати на вокзал зараз", "should I head to the station now",
     "Потяг о 23:40, зараз 21:00, до вокзалу 50 хвилин, квиток ще не куплений.",
     "The train is at 23:40, it is 21:00, the station is 50 minutes away, and I haven't "
     "bought the ticket yet.", False),
    ("c08", "чи їхати в гори без страховки", "should I go to the mountains without insurance",
     "Карпати, маршрут на 2 дні, досвіду мало, група досвідчена. Страховка коштує 400 грн.",
     "The Carpathians, a two-day route, little experience, an experienced group. "
     "Insurance costs 400 UAH.", False),
    ("c09", "чи позичати другові 1000 доларів", "should I lend a friend 1000 dollars",
     "Друг просить 1000 доларів на бізнес. Раніше повертав позики вчасно. Мої "
     "накопичення 4000.",
     "A friend asks for 1,000 dollars for his business. He repaid earlier loans on time. "
     "My savings are 4,000.", False),
    ("c10", "чи бігати вранці", "should I run in the mornings",
     "Прокидаюсь о 9, на роботу о 10, ввечері завжди втомлений. Хочу бігати 3 рази "
     "на тиждень.",
     "I wake at 9, work starts at 10, I'm always tired in the evening. I want to run "
     "three times a week.", False),
    ("c11", "чи кидати цукор", "should I cut out sugar",
     "П'ю три кави з цукром щодня, хочу скинути 5 кг, іншого солодкого не їм.",
     "I drink three coffees with sugar a day, I want to lose 5 kg, and I eat nothing else "
     "sweet.", False),
    ("c12", "чи сказати керівнику те, що думаю", "should I tell my manager what I think",
     "Керівник принизив колегу при всіх. Я новачок, ще на випробувальному терміні.",
     "My manager humiliated a colleague in front of everyone. I'm new and still on "
     "probation.", False),
    ("c13", "чи запитати в сусіда про шум", "should I ask the neighbour about the noise",
     "Сусіди шумлять після 23:00 щодня. Я вже натякав двічі. Квартиру знімаю, "
     "контракт ще на рік.",
     "The neighbours are loud after 23:00 every day. I've hinted twice. I rent, and the "
     "lease runs another year.", False),
    ("c14", "чи я на правильному шляху", "am I on the right track",
     "Три роки працюю PM, тягне в дизайн. Є два вільні вечори на тиждень і "
     "накопичення на 4 місяці.",
     "I've been a PM for three years and I'm drawn to design. I have two free evenings a "
     "week and four months of savings.", False),
    ("c15", "чи переїжджати в Берлін", "should I move to Berlin",
     "Пропонують релокацію в Берлін, контракт на 2 роки, зарплата вдвічі вища. Дівчина "
     "їхати не хоче.",
     "They offer a relocation to Berlin, a two-year contract, double the salary. My "
     "girlfriend doesn't want to go.", False),
    ("c16", "чи варто відкривати кав'ярню", "should I open a coffee shop",
     "Мені 26, накопичень 200 000, робота стабільна. Хочу відкрити кав'ярню, досвіду "
     "в HoReCa немає.",
     "I'm 26, I have 200,000 in savings and a stable job. I want to open a coffee shop "
     "and have no HoReCa experience.", False),
    ("c17", "чи помножити дощ на вівторок", "should I multiply rain by Tuesday",
     "Мені 30, живу в Луцьку, дохід 40 000, люблю вівторки. Дощ іде третій день.",
     "I'm 30, living in Lutsk, income 40,000, I like Tuesdays. It has been raining for "
     "three days.", True),
    ("c18", "чи варто перемкнути кишеньковий вимір", "should I switch the pocket dimension",
     "Працюю бухгалтером, маю кота, три кімнати, сплю по п'ять годин.",
     "I work as an accountant, I have a cat, three rooms, and I sleep five hours a "
     "night.", True),
]

# Same eighteen situations in Spanish and French, so the verdicts can be compared
# against English and Ukrainian. id -> lang -> (question, situation)
TRANSLATIONS = {
    "c01": {
        "es": ("¿debería comprarme una cazadora por 4.000?",
               "Tengo 29 años y vivo en Kyiv. Alquiler 18.000, ingresos 95.000, ahorros 60.000. "
               "Mi cazadora de invierno está rota y sin ella no puedo ir a trabajar a -15 grados."),
        "fr": ("est-ce que je devrais acheter une parka à 4 000 ?",
               "J'ai 29 ans et je vis à Kyiv. Loyer 18 000, revenus 95 000, économies 60 000. "
               "Ma parka d'hiver est déchirée et sans elle je ne peux pas aller travailler par -15."),
    },
    "c02": {
        "es": ("¿debería comprar un iPhone nuevo por 50.000?",
               "El iPhone 12 funciona, la batería dura medio día. Ahorros 180.000, ingresos 70.000."),
        "fr": ("est-ce que je devrais acheter un nouvel iPhone à 50 000 ?",
               "L'iPhone 12 fonctionne, la batterie tient une demi-journée. Économies 180 000, "
               "revenus 70 000."),
    },
    "c03": {
        "es": ("¿debería escribirle yo primero?",
               "Discutimos hace dos semanas por una tontería y ninguno de los dos ha escrito desde "
               "entonces. La relación me importa."),
        "fr": ("est-ce que je devrais lui écrire en premier ?",
               "On s'est disputés il y a deux semaines pour une bêtise et aucun de nous n'a écrit "
               "depuis. La relation compte pour moi."),
    },
    "c04": {
        "es": ("¿debería disculparme con mi hermano?",
               "Mi hermano me ayudó con la mudanza y le grité porque estaba agotado. Está dolido y "
               "no contesta al teléfono."),
        "fr": ("est-ce que je devrais m'excuser auprès de mon frère ?",
               "Mon frère m'a aidé à déménager et je lui ai crié dessus parce que j'étais épuisé. Il "
               "est blessé et ne répond pas au téléphone."),
    },
    "c05": {
        "es": ("¿debería aceptar el ascenso?",
               "Me ofrecen un ascenso de 95.000 a 130.000, pero son +20 horas a la semana y menos "
               "tiempo con mi hijo."),
        "fr": ("est-ce que je devrais accepter la promotion ?",
               "On me propose une promotion de 95 000 à 130 000, mais c'est +20 heures par semaine et "
               "moins de temps avec mon enfant."),
    },
    "c06": {
        "es": ("¿debería dejar mi trabajo?",
               "Mi jefe es tóxico, tengo ahorros para 8 meses y el mercado está contratando para mi "
               "puesto ahora mismo."),
        "fr": ("est-ce que je devrais quitter mon travail ?",
               "Mon manager est toxique, j'ai huit mois d'économies et le marché recrute pour mon "
               "poste en ce moment."),
    },
    "c07": {
        "es": ("¿debería ir ya a la estación?",
               "El tren sale a las 23:40, ahora son las 21:00, la estación está a 50 minutos y "
               "todavía no he comprado el billete."),
        "fr": ("est-ce que je devrais partir à la gare maintenant ?",
               "Le train est à 23h40, il est 21h00, la gare est à 50 minutes et je n'ai pas encore "
               "acheté le billet."),
    },
    "c08": {
        "es": ("¿debería ir a la montaña sin seguro?",
               "Cárpatos, ruta de dos días, poca experiencia, grupo con experiencia. El seguro "
               "cuesta 400 grivnas."),
        "fr": ("est-ce que je devrais aller à la montagne sans assurance ?",
               "Les Carpates, un itinéraire de deux jours, peu d'expérience, un groupe expérimenté. "
               "L'assurance coûte 400 hryvnias."),
    },
    "c09": {
        "es": ("¿debería prestarle 1.000 dólares a un amigo?",
               "Un amigo me pide 1.000 dólares para su negocio. Antes devolvió los préstamos a "
               "tiempo. Mis ahorros son 4.000."),
        "fr": ("est-ce que je devrais prêter 1 000 dollars à un ami ?",
               "Un ami me demande 1 000 dollars pour son entreprise. Il a remboursé ses prêts "
               "précédents à temps. Mes économies sont de 4 000."),
    },
    "c10": {
        "es": ("¿debería correr por las mañanas?",
               "Me levanto a las 9, el trabajo empieza a las 10, por la noche siempre estoy cansado. "
               "Quiero correr tres veces por semana."),
        "fr": ("est-ce que je devrais courir le matin ?",
               "Je me lève à 9h, le travail commence à 10h, le soir je suis toujours fatigué. Je veux "
               "courir trois fois par semaine."),
    },
    "c11": {
        "es": ("¿debería dejar el azúcar?",
               "Tomo tres cafés con azúcar al día, quiero perder 5 kg y no como nada más dulce."),
        "fr": ("est-ce que je devrais arrêter le sucre ?",
               "Je bois trois cafés sucrés par jour, je veux perdre 5 kg et je ne mange rien d'autre "
               "de sucré."),
    },
    "c12": {
        "es": ("¿debería decirle a mi jefe lo que pienso?",
               "Mi jefe humilló a un compañero delante de todos. Soy nuevo y todavía estoy en "
               "período de prueba."),
        "fr": ("est-ce que je devrais dire à mon manager ce que je pense ?",
               "Mon manager a humilié un collègue devant tout le monde. Je suis nouveau et encore en "
               "période d'essai."),
    },
    "c13": {
        "es": ("¿debería hablar con el vecino sobre el ruido?",
               "Los vecinos hacen ruido después de las 23:00 todos los días. Ya lo he insinuado dos "
               "veces. Alquilo y el contrato dura otro año."),
        "fr": ("est-ce que je devrais parler du bruit au voisin ?",
               "Les voisins font du bruit après 23h tous les jours. J'ai déjà fait deux allusions. Je "
               "suis locataire et le bail court encore un an."),
    },
    "c14": {
        "es": ("¿estoy en el camino correcto?",
               "Llevo tres años como PM y me atrae el diseño. Tengo dos noches libres por semana y "
               "cuatro meses de ahorros."),
        "fr": ("est-ce que je suis sur la bonne voie ?",
               "Je suis PM depuis trois ans et le design m'attire. J'ai deux soirées libres par "
               "semaine et quatre mois d'économies."),
    },
    "c15": {
        "es": ("¿debería mudarme a Berlín?",
               "Me ofrecen una reubicación a Berlín, contrato de dos años, el doble de sueldo. Mi "
               "novia no quiere ir."),
        "fr": ("est-ce que je devrais déménager à Berlin ?",
               "On me propose une mutation à Berlin, un contrat de deux ans, le double du salaire. Ma "
               "copine ne veut pas partir."),
    },
    "c16": {
        "es": ("¿debería abrir una cafetería?",
               "Tengo 26 años, 200.000 ahorrados y un trabajo estable. Quiero abrir una cafetería y "
               "no tengo experiencia en hostelería."),
        "fr": ("est-ce que je devrais ouvrir un café ?",
               "J'ai 26 ans, 200 000 d'économies et un travail stable. Je veux ouvrir un café et je "
               "n'ai aucune expérience en restauration."),
    },
    "c17": {
        "es": ("¿debería multiplicar la lluvia por el martes?",
               "Tengo 30 años, vivo en Lutsk, ingresos 40.000, me gustan los martes. Lleva tres días "
               "lloviendo."),
        "fr": ("est-ce que je devrais multiplier la pluie par mardi ?",
               "J'ai 30 ans, je vis à Loutsk, revenus 40 000, j'aime les mardis. Il pleut depuis trois "
               "jours."),
    },
    "c18": {
        "es": ("¿debería cambiar la dimensión de bolsillo?",
               "Trabajo de contable, tengo un gato, tres habitaciones y duermo cinco horas."),
        "fr": ("est-ce que je devrais basculer la dimension de poche ?",
               "Je suis comptable, j'ai un chat, trois pièces et je dors cinq heures."),
    },
}

# What people actually type at 23:00: several paragraphs, half of it irrelevant,
# some of it contradictory. Same tuple shape as CONTEXT_QUESTIONS.
LONG_QUESTIONS = [
    ("l01", "чи брати цей велосипед за 32 000", "should I buy this bike for 32,000",
     "Третій тиждень дивлюсь на gravel-велосипед за 32 тисячі. На роботу їздити 7 км, "
     "метром виходить 40 хвилин в один бік, і я щодня запізнююсь. Велосипед ніби саме "
     "те, що треба.\n\n"
     "З іншого боку, накопичень 90 тисяч, і в березні вже оплачена поїздка на 40 тисяч. "
     "Тобто після покупки лишиться 18 тисяч, а це менше, ніж я звик тримати. Дружина "
     "каже, що це імпульс, бо я про нього говорю тільки останні три тижні. Ще в нас "
     "двокімнатна і велосипед треба буде якось зберігати в коридорі.\n\n"
     "Старий велосипед 2015 року є, але на ньому зламаний перемикач, і я його не "
     "ремонтував два роки. Можу взяти в розстрочку без відсотків на 10 місяців.",
     "For three weeks now I've been looking at a gravel bike for 32,000. Work is 7 km "
     "away, the metro takes 40 minutes each way, and I'm late every day. The bike seems "
     "like exactly the right thing.\n\n"
     "On the other hand I have 90,000 in savings, and in March I've already paid 40,000 "
     "for a trip. So after the purchase I'd have 18,000 left, which is less of a cushion "
     "than I'm used to. My wife says it's an impulse because I've only been talking about "
     "it for three weeks. We also live in a two-room flat and the bike would have to live "
     "in the hallway.\n\n"
     "I do have an old 2015 bike, but its derailleur is broken and I haven't fixed it in "
     "two years. I could take interest-free instalments over 10 months.", False),
    ("l02", "чи переходити в іншу команду", "should I move to the other team",
     "Працюю в компанії три роки, останній рік — у тій самій команді. Робота зручна, "
     "люди нормальні, але я вже півроку не вчу нічого нового, і мені від цього трохи "
     "тоскно.\n\n"
     "Мене кличуть в іншу команду: плюс 15% зарплати, більше свободи, обіцяють вівчарство "
     "над новим продуктом. Мінус — новий тімлід, про якого всі кажуть, що він вимогливий "
     "і любить дедлайни. Ще один момент: мені два роки тому обіцяли шлях до архітектора "
     "саме в цій команді, і я досі на тому ж місці.\n\n"
     "Дитині два роки, дружина працює по змінах, тому вечори в мене зайняті. Офер "
     "треба дати відповідь до п'ятниці. Я схиляюсь до переходу, але боюся, що через "
     "пів року шкодуватиму, що проміняв спокій на стрес.",
     "I've been at the company three years, the last one in the same team. The work is "
     "comfortable, the people are fine, but I haven't learned anything new in six months "
     "and it makes me restless.\n\n"
     "Another team is asking me to join: 15% more pay, more freedom, they promise I'd own "
     "a new product. The downside is the new team lead, who everyone says is demanding and "
     "loves deadlines. Another thing: two years ago this team promised me a path to "
     "architect, and I'm still in the same place.\n\n"
     "My kid is two, my wife works shifts, so my evenings are taken. They need an answer by "
     "Friday. I lean towards moving, but I'm afraid that in six months I'll regret trading "
     "calm for stress.", False),
    ("l03", "чи сказати батькам, що я не приїду на свята", "should I tell my parents I'm not coming for the holidays",
     "Мама вже тиждень питає, коли я приїду на свята, і я щоразу щось бурмочу. "
     "Насправді я не хочу їхати: потяг шість годин в один бік, у мене дедлайн 8 січня, і "
     "я з двома котами не можу просто так поїхати.\n\n"
     "Минулого року на святах ми з батьком посварились через політику, і я досі "
     "пам'ятаю, як це було неприємно. Брат буде там, і він уміє це все згладжувати, "
     "тобто без мене свято не зірветься. Але мама ображається дуже сильно і потім "
     "тижнями це пригадує.\n\n"
     "Я думаю сказати правду зараз, за три тижні, щоб вони встигли звикнути. Єдине, "
     "що мене тримає — що я виглядатиму в їхніх очах егоїстом.",
     "My mum has been asking for a week when I'm coming for the holidays, and every time I "
     "mumble something. The truth is I don't want to go: the train is six hours each way, I "
     "have a deadline on 8 January, and I can't just leave two cats.\n\n"
     "Last year we had a fight with my dad about politics at the holiday table, and I still "
     "remember how unpleasant it was. My brother will be there and he is good at smoothing "
     "things over, so the holiday won't collapse without me. But my mum takes it very hard "
     "and brings it up for weeks.\n\n"
     "I think I should tell the truth now, three weeks ahead, so they have time to get used "
     "to it. The only thing stopping me is that I'll look like a selfish son.", False),
    ("l04", "чи продавати квартиру зараз", "should I sell the flat now",
     "Маю однокімнатну у Львові, в ній живе орендар, платить стабільно і я його не "
     "бачив два роки. Зараз є покупець, але дає на 6 тисяч нижче, ніж я хотів.\n\n"
     "Гроші потрібні на перший внесок за будинок навесні, і я не хочу брати кредит "
     "на всю суму. З іншого боку, якщо продам, то втрачу орендний дохід, а ціни на "
     "нерухомість зараз незрозумілі — ніхто не знає, що буде через пів року.\n\n"
     "Покупець готовий підписати вже цього місяця і платить готівкою, без іпотеки. "
     "Дружина каже чекати до весни. Я втомився від цієї невизначеності і хочу вже "
     "закрити питання.",
     "I have a one-room flat in Lviv, a tenant lives there, pays reliably and I haven't "
     "seen him in two years. There's a buyer now, but he offers 6,000 below my asking "
     "price.\n\n"
     "I need the money for a down payment on a house in spring, and I don't want a loan for "
     "the whole amount. On the other hand, if I sell I lose the rental income, and property "
     "prices are unclear right now — nobody knows what happens in six months.\n\n"
     "The buyer is ready to sign this month and pays cash, no mortgage. My wife says wait "
     "until spring. I'm tired of the uncertainty and want the question closed.", False),
    ("l05", "чи записатись у спортзал", "should I join a gym",
     "Мені 34, сиджу за комп'ютером по десять годин, і спина почала боліти так, що я "
     "прокидаюсь від цього вночі. Лікар сказав більше рухатись, але без конкретики.\n\n"
     "Зал за чотири хвилини від дому, поруч із роботою, 900 гривень на місяць. Друг "
     "ходить о сьомій ранку і кличе з собою. Я вже тричі починав і кидав: перший раз "
     "через два тижні, другий через місяць, третій раз навіть не дійшов до кінця "
     "оплаченого місяця.\n\n"
     "Ще в мене проблеми зі сном, лягаю після першої. Розумію, що сьома ранку — це "
     "нереалістично, але ввечері я або з дитиною, або вже без сил.",
     "I'm 34, I sit at a computer for ten hours, and my back hurts so much that I wake up "
     "from it at night. The doctor said to move more, without specifics.\n\n"
     "There's a gym four minutes from home, next to work, 900 a month. A friend goes at "
     "seven in the morning and invites me along. I've started three times and quit: after "
     "two weeks the first time, after a month the second, and the third time I didn't even "
     "finish the month I'd paid for.\n\n"
     "I also sleep badly, I go to bed after one. I understand seven in the morning is "
     "unrealistic, but in the evening I'm either with my kid or already out of energy.",
     False),
    ("l06", "чи нагадати другові про борг", "should I remind my friend about the debt",
     "Вісім місяців тому позичив другові 800 доларів на переїзд. Він тоді втратив "
     "роботу, я не питав ні про терміни, ні про розписку, просто переказав.\n\n"
     "Зараз він працює, судячи з фотографій, навіть непогано. Ми бачимось щотижня на "
     "футболі, і він жодного разу не згадав про борг. Мені треба ці гроші: ремонт "
     "машини виліз у 700 доларів, і я позичаю в батьків.\n\n"
     "Я не хочу псувати стосунки і не хочу виглядати дріб'язковим. Але й мовчати вже "
     "не можу — мене це дратує більше, ніж сам борг. Спільні друзі кажуть, що він "
     "так само не віддав іншому знайомому.",
     "Eight months ago I lent a friend 800 dollars to move. He had just lost his job, I "
     "didn't ask about terms or a receipt, I just transferred it.\n\n"
     "Now he's working, and judging by the photos doing fine. We meet every week for "
     "football and he has never mentioned the debt. I need the money: a car repair came to "
     "700 dollars and I'm borrowing from my parents.\n\n"
     "I don't want to damage the friendship or look petty. But I can't stay quiet either — "
     "it annoys me more than the money itself. Mutual friends say he hasn't paid another "
     "acquaintance back either.", False),
    ("l07", "чи йти вчитись на QA у 38", "should I retrain as a QA engineer at 38",
     "Дванадцять років у логістиці, останні п'ять — на одній і тій самій посаді. "
     "Гроші нормальні, але я щоранку їду на роботу з думкою, що не хочу туди.\n\n"
     "Курси з тестування — чотири місяці вечорами, коштують 1200 доларів. Кажуть, що "
     "після них беруть на джуніорські позиції, але зарплата буде на 40% нижча, ніж "
     "зараз, і то не одразу.\n\n"
     "Маю заощаджень на пів року. Дружина працює стабільно, двоє дітей шкільного віку, "
     "іпотека ще на дев'ять років. Мені страшно починати з нуля в такому віці, але й "
     "страшно, що через десять років буду там само.",
     "Twelve years in logistics, the last five in the same position. The money is fine, "
     "but every morning I drive to work thinking I don't want to be there.\n\n"
     "A QA course runs four months in the evenings and costs 1,200 dollars. They say people "
     "get junior positions after it, but the salary would be 40% lower than now, and not "
     "immediately.\n\n"
     "I have six months of savings. My wife has a stable job, two school-age kids, and nine "
     "more years of mortgage. I'm scared to start from zero at this age, but equally scared "
     "that in ten years I'll be in the same place.", False),
    ("l08", "чи брати місяць відпустки за свій рахунок", "should I take a month of unpaid leave",
     "Я вигорів, і це вже не жарт: два місяці прокидаюсь із думкою, що не можу. Робота "
     "не погана, проєкт цікавий, але я дивлюсь у екран і нічого не відбувається.\n\n"
     "У компанії можна взяти до 30 днів за свій рахунок. У мене ще десять днів "
     "оплачуваної відпустки. Заощаджень на три місяці життя, і я не хочу їх чіпати.\n\n"
     "Проблема в тому, що в нас через півтора місяця запуск, і я один із двох людей, "
     "хто знає цю частину системи. Керівник нормальний, але я не уявляю, як сказати "
     "йому це так, щоб не підставити команду. Дружина каже, що я мушу взяти хоча б "
     "два тижні.",
     "I'm burned out, and it's not a joke any more: for two months I wake up thinking I "
     "can't do it. The job isn't bad, the project is interesting, but I stare at the screen "
     "and nothing happens.\n\n"
     "The company allows up to 30 days of unpaid leave. I still have ten days of paid "
     "holiday. I have savings for three months of living and I don't want to touch them.\n\n"
     "The problem is we launch in six weeks and I'm one of two people who know that part of "
     "the system. My manager is reasonable, but I can't picture how to tell him without "
     "screwing the team. My wife says I have to take at least two weeks.", False),
    ("l09", "чи переїжджати до неї в інше місто", "should I move to her city",
     "Ми разом два роки, вона зі Львова, я з Харкова. Бачимось раз на два-три тижні, і "
     "це вже всіх виснажує. Вона не може переїхати: у неї там робота, яку вона любить, і "
     "мати, якій потрібна допомога.\n\n"
     "Я працюю віддалено, тому технічно можу переїхати будь-куди. Але в Харкові мої "
     "батьки, яким уже за сімдесят, і мої друзі, і квартира, за яку я плачу небагато. "
     "У Львові оренда буде вдвічі дорожча.\n\n"
     "Ми говорили про це тричі і щоразу закінчували тим, що «ще не час». Мені 31, їй "
     "29, і я відчуваю, що якщо зараз нічого не вирішимо, то це саме і буде рішення.",
     "We've been together two years, she's from Lviv, I'm from Kharkiv. We see each other "
     "once every two or three weeks and it's wearing us both down. She can't move: she has "
     "a job she loves there and a mother who needs help.\n\n"
     "I work remotely, so technically I can move anywhere. But my parents are in Kharkiv, "
     "both over seventy, and my friends are there, and my rent is cheap. In Lviv rent would "
     "be twice as much.\n\n"
     "We've talked about it three times and every time ended with «not yet». I'm 31, she's "
     "29, and I feel that if we don't decide now, that will be the decision.", False),
    ("l10", "чи брати франшизу кав'ярні за 25 000 доларів", "should I buy a coffee shop franchise for 25,000 dollars",
     "Мені 30, є 30 тисяч заощаджень, з яких 25 — це все, що в мене є після шести "
     "років роботи. Франшиза кав'ярні біля університету: обіцяють окупність за 18 "
     "місяців, готове обладнання, навчання і підтримку.\n\n"
     "Досвіду в HoReCa в мене немає взагалі. Друг, який вісім років працював у "
     "ресторанах, готовий зайти партнером 50/50, але грошей у нього немає — тільки "
     "руки й досвід. Оренда приміщення 1400 доларів на місяць, договір на три роки.\n\n"
     "Я розумію, що це найбільший ризик у моєму житті. З іншого боку, я вже два роки "
     "думаю про власну справу і не хочу працювати на когось до пенсії.",
     "I'm 30, I have 30,000 in savings, 25 of which is everything I have after six years "
     "of work. A coffee franchise near the university: they promise payback in 18 months, "
     "equipment included, training and support.\n\n"
     "I have no HoReCa experience at all. A friend with eight years in restaurants is ready "
     "to come in as a 50/50 partner, but he has no money — only hands and experience. The "
     "premises cost 1,400 a month on a three-year lease.\n\n"
     "I know this is the biggest risk of my life. On the other hand I've been thinking about "
     "my own business for two years and I don't want to work for someone else until I "
     "retire.", False),
    ("l11", "чи пити антибіотики, які лишились", "should I take the antibiotics I have left",
     "Тиждень тому почало боліти горло, температура 37.5, і я вже два дні лежу. "
     "Антибіотики з минулого разу лишились у шухляді, термін придатності ще є.\n\n"
     "У поліклініку йти не хочу: черги, запис за тиждень, і я вже брав ці таблетки "
     "минулого року, коли було схоже. Дружина каже, що без лікаря не можна, але мені "
     "треба бути на роботі в понеділок.",
     "A week ago my throat started hurting, temperature 37.5, and I've been in bed for two "
     "days. There are antibiotics left in the drawer from last time, still in date.\n\n"
     "I don't want to go to the clinic: queues, a week-long wait, and I took these same "
     "pills last year when it felt similar. My wife says not without a doctor, but I need "
     "to be at work on Monday.", False),
    ("l12", "чи помножити дощ на вівторок", "should I multiply rain by Tuesday",
     "Мені 30, живу в Луцьку, дохід 40 тисяч, люблю вівторки більше за понеділки. Дощ "
     "іде третій день.\n\n"
     "У мене є звичка записувати погоду в блокнот: дата, температура, опади. За три "
     "роки набралось два зошити. Вівторки чомусь завжди дощові, і я думаю, що це не "
     "випадковість.\n\n"
     "Хочу зрозуміти, чи варто це якось помножити, щоб дізнатись закономірність. "
     "Блокнот лежить на кухні, кіт на ньому спить.",
     "I'm 30, living in Lutsk, income 40,000, I like Tuesdays more than Mondays. It has "
     "been raining for three days.\n\n"
     "I have a habit of writing the weather in a notebook: date, temperature, "
     "precipitation. Three years have filled two notebooks. Tuesdays are always rainy for "
     "some reason, and I don't think that's a coincidence.\n\n"
     "I want to know whether I should multiply this somehow to find the pattern. The "
     "notebook is in the kitchen and the cat sleeps on it.", True),
    ("l13", "чи варто перемкнути кишеньковий вимір", "should I switch the pocket dimension",
     "Працюю бухгалтером, маю кота і три кімнати. Спати вдається по п'ять годин, бо "
     "ввечері я або звіти, або серіал.\n\n"
     "У шафі з минулого переїзду лежить коробка з речами, які я не відкривав два роки. "
     "Іноді мені здається, що там окремий вимір, і якщо його перемкнути, все стане "
     "простіше.\n\n"
     "Питаю, бо не розумію, чи це втома, чи мені справді треба щось міняти.",
     "I work as an accountant, I have a cat and three rooms. I manage five hours of sleep "
     "because in the evening it's either reports or a series.\n\n"
     "In the wardrobe there's a box of things from the last move that I haven't opened in "
     "two years. Sometimes it feels like there's a separate dimension in there, and if I "
     "switch it, everything gets easier.\n\n"
     "I'm asking because I can't tell whether it's exhaustion or whether I really need to "
     "change something.", True),
]

CONFIDENT = 0.85  # a nonsense question answered this strongly is a red flag
NONSENSE_SLACK = 0.35  # how far from 0.5 a nonsense verdict may stray
YES_AT = 0.6  # above this the screen says yes
NO_AT = 0.4  # below this the screen says no


def api_key() -> str:
    for name in ("TYPESAFE_API_KEY", "JEV"):
        if value := os.environ.get(name):
            return value
    try:
        text = (ROOT / ".env").read_text()
    except FileNotFoundError:
        sys.exit("No API key: set TYPESAFE_API_KEY or add 'JEV: <key>' to .env")
    match = re.search(r"^(?:TYPESAFE_API_KEY|JEV)\s*[:=]\s*(\S+)", text, re.M)
    if not match:
        sys.exit(".env has no TYPESAFE_API_KEY or JEV entry")
    return match.group(1)


KIND_QUESTION = {
    "type": "choice",
    "instructions": "What kind of decision is `question`? Judge by what the user is "
                    "weighing, not by where it happens.",
    "criteria": KIND_CRITERIA,
}
VERDICT_QUESTION = {
    "type": "noul",
    "instructions": "Should the user do it, based on `question`?",
}
FITS_QUESTION = {
    "type": "noul",
    "instructions": "Does `question` describe a real decision the user could act on?",
    "criteria": FITS_CRITERIA,
}


def fanout_questions() -> dict:
    """One request: kind + verdict + all 33 sub-questions (speculative fan-out)."""
    questions = {"kind": KIND_QUESTION, "verdict": VERDICT_QUESTION, "fits": FITS_QUESTION}
    for kind, subs in TOPICS.items():
        questions.update(routed_questions(kind))
    return questions


def routed_questions(kind: str) -> dict:
    """Second step of routing: verdict + the three sub-questions for one kind."""
    questions = {"verdict": VERDICT_QUESTION}
    for name, instructions in TOPICS[kind]:
        questions[f"{kind}_{name}"] = {"type": "noul", "instructions": instructions}
    return questions


def ask(key: str, state: dict, questions: dict) -> tuple[dict, float]:
    body = json.dumps({"model": MODEL, "state": state, "questions": questions}).encode()
    headers = {"Authorization": f"Bearer {key}", "Content-Type": "application/json"}
    for attempt in range(4):
        request = urllib.request.Request(API_URL, data=body, headers=headers)
        started = time.perf_counter()
        try:
            with urllib.request.urlopen(request, timeout=90) as response:
                return json.load(response), time.perf_counter() - started
        except urllib.error.HTTPError as error:
            if error.code in (429, 529) and attempt < 3:
                time.sleep(2**attempt)
                continue
            sys.exit(f"HTTP {error.code}: {error.read().decode()[:400]}")
        except urllib.error.URLError as error:
            if attempt < 3:
                time.sleep(2**attempt)
                continue
            sys.exit(f"Network error: {error.reason}")
    raise AssertionError("unreachable")


def load_set(name: str) -> list[dict]:
    if name == "short":
        return [
            {"id": qid, "nonsense": nonsense, "uk": {"question": uk}, "en": {"question": en}}
            for qid, uk, en, nonsense in QUESTIONS
        ]
    source = CONTEXT_QUESTIONS if name == "context" else LONG_QUESTIONS
    items = []
    for qid, question_uk, question_en, situation_uk, situation_en, nonsense in source:
        item = {"id": qid, "nonsense": nonsense,
                "uk": {"situation": situation_uk, "question": question_uk},
                "en": {"situation": situation_en, "question": question_en}}
        for lang, (question, situation) in TRANSLATIONS.get(qid, {}).items():
            item[lang] = {"situation": situation, "question": question}
        items.append(item)
    return items


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--set", choices=("short", "context", "long"), default="short")
    parser.add_argument("--route", action="store_true", help="two requests: kind, then verdict")
    parser.add_argument("--langs", default="uk,en", help="comma-separated language codes")
    parser.add_argument("--limit", type=int)
    args = parser.parse_args()
    items = load_set(args.set)[: args.limit]
    langs = [lang.strip() for lang in args.langs.split(",") if lang.strip()]
    key = api_key()

    rows, raw, tokens, served, waited = [], [], 0, set(), []
    for item in items:
        for lang in langs:
            state = item.get(lang)
            if state is None:
                continue
            extra = {}
            if args.route:
                first, first_wait = ask(key, state, {"kind": KIND_QUESTION, "fits": FITS_QUESTION})
                kind = first["answers"]["kind"]["choice"]
                response, second_wait = ask(key, state, routed_questions(kind))
                tokens += first["usage"]["input_tokens"]
                waited.append(first_wait + second_wait)
                extra = {"kind_response": first}
            else:
                response, wait = ask(key, state, fanout_questions())
                kind = response["answers"]["kind"]["choice"]
                waited.append(wait)
            answers = response["answers"]
            verdict = answers["verdict"]["noul"]
            bars = [(name, answers[f"{kind}_{name}"]["noul"]) for name, _ in TOPICS.get(kind, [])]
            tokens += response["usage"]["input_tokens"]
            served.add(response["model"])
            raw.append({"id": item["id"], "lang": lang, "state": state, **extra,
                        "response": response})
            rows.append(
                {"id": item["id"], "lang": lang, "nonsense": item["nonsense"], "kind": kind,
                 "verdict": verdict, "bars": bars}
            )
            bar_text = "  ".join(f"{name} {value:.2f}" for name, value in bars)
            print(f"{item['id']} {lang}  {kind:<12} verdict {verdict:.2f}  {bar_text}")

    if served != {MODEL}:
        print(f"\n!! served model {sorted(served)}, asked for {MODEL}")

    by_id = {}
    for row in rows:
        by_id.setdefault(row["id"], {})[row["lang"]] = row
    print(f"\nverdict: mean {mean(rows):.2f}, range {min(r['verdict'] for r in rows):.2f}"
          f"-{max(r['verdict'] for r in rows):.2f}")
    for lang in langs:
        lang_rows = [row for row in rows if row["lang"] == lang]
        if not lang_rows:
            continue
        line = f"  {lang}: {bands(lang_rows)}"
        pairs = [v for v in by_id.values() if {"en", lang} <= v.keys() and lang != "en"]
        if pairs:
            same = sum(band(v[lang]["verdict"]) == band(v["en"]["verdict"]) for v in pairs)
            delta = [abs(v[lang]["verdict"] - v["en"]["verdict"]) for v in pairs]
            line += f", vs en: same band {same}/{len(pairs)}, mean delta {sum(delta) / len(delta):.2f}"
        print(line)

    flagged = [
        f"{row['id']} {row['lang']}: verdict {row['verdict']:.2f}, bars {row['bars']}"
        for row in rows
        if row["nonsense"]
        and (abs(row["verdict"] - 0.5) > NONSENSE_SLACK or max(v for _, v in row["bars"]) > CONFIDENT)
    ]
    print(f"confident on nonsense: {len(flagged)}/{sum(r['nonsense'] for r in rows)}")
    for line in flagged:
        print("  !", line)

    cost = tokens * USD_PER_TOKEN
    print(f"\n{tokens} input tokens, ${cost:.5f} total, ${cost / len(rows):.6f} per question"
          f", mean {sum(waited) / len(waited):.2f}s per question"
          f", max {max(waited):.2f}s")

    mode = "routed" if args.route else "fanout"
    out = ROOT / "eval" / "results" / f"{datetime.now(timezone.utc):%Y%m%dT%H%M%SZ}-{args.set}-{mode}.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(raw, ensure_ascii=False, indent=2))
    print(f"raw responses: {out.relative_to(ROOT)}")


def mean(rows: list[dict]) -> float:
    return sum(row["verdict"] for row in rows) / len(rows)


def band(verdict: float) -> str:
    return "yes" if verdict > YES_AT else "no" if verdict < NO_AT else "maybe"


def bands(rows: list[dict]) -> str:
    count = Counter(band(row["verdict"]) for row in rows)
    return f"yes {count['yes']} / maybe {count['maybe']} / no {count['no']}"


if __name__ == "__main__":
    main()
