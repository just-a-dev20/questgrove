/// Catalog source text.
///
/// A block starts with `# id|English|German|icon|category`, followed by five
/// practices (two easy, two medium, one hard) and three milestones, each as
/// `English|German`. A trailing `|s` marks an area that can reveal something
/// about health, sex life or beliefs.
const catalogSource = r'''
# fitness|Fitness|Fitness|dumbbell|body
Do a 10-minute warm-up|10 Minuten aufwärmen
Take the stairs all day|Den ganzen Tag die Treppe nehmen
Finish a 25-minute workout|Ein 25-Minuten-Workout schaffen
Train a muscle group you usually skip|Eine Muskelgruppe trainieren, die du sonst auslässt
Complete a 45-minute full-body session|45 Minuten Ganzkörpertraining durchziehen
Write down a training plan for four weeks|Einen Trainingsplan für vier Wochen aufschreiben
Train three times in one week|Dreimal in einer Woche trainieren
Keep your plan for a whole month|Deinen Plan einen ganzen Monat einhalten
# strength|Strength Training|Krafttraining|dumbbell|body
Practise the form of one exercise|Die Technik einer Übung üben
Hold a plank twice|Zweimal die Planke halten
Do three sets of a pushing exercise|Drei Sätze einer Drückübung machen
Do three sets of a pulling exercise|Drei Sätze einer Zugübung machen
Finish a heavy lower-body session|Ein schweres Beintraining schaffen
Log every set for two weeks|Zwei Wochen lang jeden Satz notieren
Add weight to a main lift with clean form|Bei einer Hauptübung sauber mehr Gewicht bewegen
Reach a strength goal you set yourself|Ein selbst gesetztes Kraftziel erreichen
# running|Running|Laufen|run|body
Walk briskly for 20 minutes|20 Minuten zügig gehen
Do five minutes of running drills|Fünf Minuten Lauf-ABC machen
Go for an easy 20-minute run|20 Minuten locker laufen
Run in intervals for 20 minutes|20 Minuten Intervalle laufen
Run longer than your last run|Länger laufen als beim letzten Mal
Run 20 minutes without stopping|20 Minuten ohne Pause laufen
Run 5 kilometres in one go|5 Kilometer am Stück laufen
Run 10 kilometres or finish a race|10 Kilometer laufen oder einen Lauf beenden
# walking|Daily Walks|Tägliche Spaziergänge|walk|body
Walk for ten minutes after a meal|Nach dem Essen zehn Minuten gehen
Make one phone call while walking|Ein Telefonat im Gehen führen
Walk for 30 minutes outside|30 Minuten draußen gehen
Leave one stop early and walk|Eine Station früher aussteigen und laufen
Walk for a full hour|Eine ganze Stunde gehen
Find three routes you like|Drei Lieblingsstrecken finden
Walk every day for one week|Eine Woche lang jeden Tag gehen
Walk 15 kilometres in one day|15 Kilometer an einem Tag gehen
# cycling|Cycling|Radfahren|bike|body
Check tyres and brakes|Reifen und Bremsen prüfen
Ride one errand instead of driving|Eine Besorgung mit dem Rad erledigen
Ride for 30 minutes|30 Minuten Rad fahren
Ride a route with a climb|Eine Strecke mit Steigung fahren
Ride for 90 minutes|90 Minuten Rad fahren
Fix a flat tyre yourself|Einen Platten selbst reparieren
Ride 40 kilometres in one day|40 Kilometer an einem Tag fahren
Complete a full-day tour|Eine Tagestour schaffen
# swimming|Swimming|Schwimmen|pool|body
Practise breathing out under water|Das Ausatmen unter Wasser üben
Swim four relaxed lengths|Vier lockere Bahnen schwimmen
Swim for 20 minutes|20 Minuten schwimmen
Work on one stroke with drills|Eine Schwimmart mit Technikübungen verbessern
Swim 1,000 metres in one session|1.000 Meter in einer Einheit schwimmen
Swim 200 metres without a break|200 Meter ohne Pause schwimmen
Learn a second stroke|Eine zweite Schwimmart lernen
Swim 2 kilometres in one session|2 Kilometer in einer Einheit schwimmen
# yoga|Yoga|Yoga|yoga|body
Do five sun salutations|Fünf Sonnengrüße machen
Hold one resting pose for three minutes|Drei Minuten in einer Ruhehaltung bleiben
Follow a 20-minute flow|Einen 20-Minuten-Flow mitmachen
Practise one balance pose on both sides|Eine Balancehaltung auf beiden Seiten üben
Practise for 45 minutes|45 Minuten üben
Learn a flow by heart|Einen Flow auswendig können
Join a class|An einem Kurs teilnehmen
Hold a pose that seemed impossible at first|Eine Haltung schaffen, die anfangs unmöglich schien
# mobility|Mobility|Beweglichkeit|stretch|body
Stretch for five minutes|Fünf Minuten dehnen
Loosen your neck and shoulders|Nacken und Schultern lockern
Do a 15-minute mobility routine|Eine 15-Minuten-Routine machen
Work on your hips|An der Hüfte arbeiten
Stretch your whole body for 30 minutes|30 Minuten den ganzen Körper dehnen
Build your own ten-minute routine|Eine eigene Zehn-Minuten-Routine bauen
Touch your toes with straight legs|Mit gestreckten Beinen die Zehen berühren
Sit in a deep squat for two minutes|Zwei Minuten in der tiefen Hocke sitzen
# climbing|Climbing|Klettern|mountain|body
Train your grip for five minutes|Fünf Minuten Griffkraft trainieren
Watch a climb and plan your moves|Eine Route lesen und die Züge planen
Climb for an hour|Eine Stunde klettern
Repeat one route with better footwork|Eine Route mit besserer Fußtechnik wiederholen
Work on a route above your level|An einer Route über deinem Niveau arbeiten
Learn a safe belay check|Den Partnercheck sicher beherrschen
Climb one grade harder than before|Einen Grad schwerer klettern als bisher
Climb on real rock with a guide or partner|Mit Guide oder Partner am echten Fels klettern
# martial_arts|Martial Arts|Kampfsport|martial|body
Practise your stance|Deinen Stand üben
Shadow-box for five minutes|Fünf Minuten Schattenboxen
Drill one combination 50 times|Eine Kombination 50-mal üben
Train conditioning for 20 minutes|20 Minuten Kondition trainieren
Attend a full training session|Ein komplettes Training besuchen
Learn to fall safely|Sicher fallen lernen
Train for eight weeks in a row|Acht Wochen in Folge trainieren
Pass a grading or spar with control|Eine Prüfung bestehen oder kontrolliert sparren
# dancing|Dancing|Tanzen|music|body
Dance to one whole song|Zu einem ganzen Lied tanzen
Practise one basic step|Einen Grundschritt üben
Follow a 20-minute lesson|Eine 20-Minuten-Lektion mitmachen
Learn eight counts of a routine|Acht Takte einer Choreografie lernen
Practise for an hour|Eine Stunde üben
Dance a full routine by heart|Eine Choreografie auswendig tanzen
Join a class or a dance night|Einen Kurs oder Tanzabend besuchen
Dance in front of other people|Vor anderen Menschen tanzen
# calisthenics|Calisthenics|Calisthenics|gym|body
Hang from a bar for 30 seconds|30 Sekunden an der Stange hängen
Do two sets of push-ups|Zwei Sätze Liegestütze machen
Practise pull-ups or negatives|Klimmzüge oder Negative üben
Train your core for 15 minutes|15 Minuten den Rumpf trainieren
Finish a full skill session|Eine ganze Skill-Einheit schaffen
Do one clean pull-up|Einen sauberen Klimmzug schaffen
Do 20 push-ups in a row|20 Liegestütze am Stück schaffen
Hold a handstand for ten seconds|Zehn Sekunden Handstand halten
# hiking|Hiking|Wandern|hike|body
Plan a route for the next free day|Eine Route für den nächsten freien Tag planen
Pack your rucksack properly|Deinen Rucksack richtig packen
Hike for an hour|Eine Stunde wandern
Walk a trail you do not know|Einen unbekannten Weg gehen
Hike for half a day|Einen halben Tag wandern
Navigate a route with a map|Eine Route mit Karte finden
Reach a summit or viewpoint|Einen Gipfel oder Aussichtspunkt erreichen
Finish a two-day hike|Eine Zweitageswanderung schaffen
# sleep|Better Sleep|Besser schlafen|sleep|health
Put your phone away before bed|Das Handy vor dem Schlafen weglegen
Air your bedroom|Das Schlafzimmer lüften
Go to bed at your planned time|Zur geplanten Zeit ins Bett gehen
Skip caffeine in the afternoon|Nachmittags auf Koffein verzichten
Keep the same wake-up time, even when free|Auch am freien Tag zur gleichen Zeit aufstehen
Write down your evening routine|Deine Abendroutine aufschreiben
Keep your bedtime for seven nights|Sieben Nächte deine Schlafenszeit einhalten
Keep a steady rhythm for a month|Einen Monat einen festen Rhythmus halten
# hydration|Drink Water|Wasser trinken|water|health
Drink a glass of water after waking up|Nach dem Aufstehen ein Glas Wasser trinken
Fill a bottle for the day|Eine Flasche für den Tag füllen
Swap one sweet drink for water|Ein süßes Getränk durch Wasser ersetzen
Drink water with every meal|Zu jeder Mahlzeit Wasser trinken
Drink only water and unsweetened tea today|Heute nur Wasser und ungesüßten Tee trinken
Find a bottle you take everywhere|Eine Flasche finden, die überall mitkommt
Replace sweet drinks for a week|Eine Woche süße Getränke ersetzen
Make water your default for a month|Einen Monat lang zuerst zu Wasser greifen
# nutrition|Eat Well|Gut essen|food|health
Eat one portion of vegetables|Eine Portion Gemüse essen
Eat one meal without a screen|Eine Mahlzeit ohne Bildschirm essen
Cook a balanced meal|Eine ausgewogene Mahlzeit kochen
Prepare lunch for tomorrow|Das Mittagessen für morgen vorbereiten
Eat five portions of fruit and vegetables|Fünf Portionen Obst und Gemüse essen
Plan your meals for a week|Deine Mahlzeiten für eine Woche planen
Learn five quick healthy recipes|Fünf schnelle gesunde Rezepte lernen
Cook at home for most of a month|Einen Monat überwiegend selbst kochen
# less_sugar|Less Sugar|Weniger Zucker|cookie|health
Read the label of one product|Die Zutaten eines Produkts lesen
Have fruit instead of sweets once|Einmal Obst statt Süßes essen
Drink coffee or tea without sugar|Kaffee oder Tee ohne Zucker trinken
Make a breakfast without added sugar|Ein Frühstück ohne Zuckerzusatz machen
Spend a day without sweets|Einen Tag ohne Süßigkeiten verbringen
Find three snacks without added sugar|Drei Snacks ohne Zuckerzusatz finden
Skip sweets on five days in a week|An fünf Tagen einer Woche auf Süßes verzichten
Enjoy sweets only on purpose for a month|Einen Monat Süßes nur bewusst genießen
# smoke_free|Smoke-Free|Rauchfrei|smokefree|health|s
Delay one craving by ten minutes|Ein Verlangen um zehn Minuten aufschieben
Write down one trigger|Einen Auslöser aufschreiben
Replace one smoking break with a walk|Eine Raucherpause durch einen Spaziergang ersetzen
Tell someone about your goal|Jemandem von deinem Ziel erzählen
Stay smoke-free all day|Den ganzen Tag rauchfrei bleiben
Pick a stop date and prepare for it|Einen Stopptag festlegen und vorbereiten
Stay smoke-free for one week|Eine Woche rauchfrei bleiben
Stay smoke-free for one month|Einen Monat rauchfrei bleiben
# drink_less|Drink Less Alcohol|Weniger Alkohol|nodrink|health|s
Order an alcohol-free drink|Ein alkoholfreies Getränk bestellen
Write down why you want to cut back|Aufschreiben, warum du weniger trinken willst
Plan an evening without alcohol|Einen Abend ohne Alkohol planen
Say no to one drink|Ein Getränk ablehnen
Spend a social evening without alcohol|Einen geselligen Abend ohne Alkohol verbringen
Find three drinks you like without alcohol|Drei alkoholfreie Lieblingsgetränke finden
Keep five days in one week alcohol-free|Fünf Tage einer Woche ohne Alkohol bleiben
Reach the monthly goal you set|Dein selbst gesetztes Monatsziel erreichen
# weight|Healthy Weight|Gesundes Gewicht|scale|health|s
Eat one meal slowly|Eine Mahlzeit langsam essen
Walk for 15 minutes|15 Minuten spazieren gehen
Cook a filling meal with vegetables|Eine sättigende Mahlzeit mit Gemüse kochen
Plan your snacks for the day|Deine Snacks für den Tag planen
Combine a workout and a home-cooked meal|Training und selbst gekochtes Essen verbinden
Set a realistic goal, ideally with a professional|Ein realistisches Ziel setzen, am besten mit Fachleuten
Keep two new habits for two weeks|Zwei neue Gewohnheiten zwei Wochen halten
Keep your new habits for two months|Deine neuen Gewohnheiten zwei Monate halten
# stress|Less Stress|Weniger Stress|spa|health|s
Take a five-minute break without a screen|Fünf Minuten Pause ohne Bildschirm machen
Breathe slowly for two minutes|Zwei Minuten langsam atmen
Cancel or move one thing|Eine Sache absagen oder verschieben
Write down everything on your mind|Alles aufschreiben, was dir im Kopf herumgeht
Keep one evening completely free|Einen Abend komplett frei halten
Name your three biggest stressors|Deine drei größten Stressquellen benennen
Set one clear boundary|Eine klare Grenze setzen
Change one lasting source of stress|Eine dauerhafte Stressquelle verändern
# anxiety|Ease Anxiety|Umgang mit Angst|heart|health|s
Name what you feel right now|Benennen, was du gerade fühlst
Notice five things around you|Fünf Dinge um dich herum wahrnehmen
Write down a worry and one next step|Eine Sorge und einen nächsten Schritt aufschreiben
Do something calming for 20 minutes|20 Minuten etwas Beruhigendes tun
Take one small step towards something you avoid|Einen kleinen Schritt auf etwas zugehen, das du meidest
Make a list of what helps you|Eine Liste machen, was dir hilft
Talk to someone you trust|Mit einer Vertrauensperson sprechen
Find out where you can get professional support|Herausfinden, wo du professionelle Hilfe bekommst
# back|Back & Posture|Rücken & Haltung|posture|health|s
Stand up once an hour|Einmal pro Stunde aufstehen
Set up your screen at eye level|Den Bildschirm auf Augenhöhe stellen
Do ten minutes of back exercises|Zehn Minuten Rückenübungen machen
Strengthen your core|Den Rumpf kräftigen
Finish a 30-minute back workout|30 Minuten Rückentraining schaffen
Arrange your workplace for your body|Deinen Arbeitsplatz passend einrichten
Exercise your back for two weeks|Zwei Wochen lang den Rücken trainieren
Keep your back routine for two months|Deine Rückenroutine zwei Monate halten
# prevention|Health Check-ups|Vorsorge|medical|health|s
Check when your last check-up was|Nachsehen, wann die letzte Vorsorge war
Put a health document in order|Ein Gesundheitsdokument einsortieren
Book one appointment|Einen Termin vereinbaren
Check your vaccination record|Deinen Impfpass prüfen
Go to a check-up|Zu einer Untersuchung gehen
List all check-ups that are due|Alle fälligen Untersuchungen auflisten
Bring your dental check-up up to date|Die Zahnvorsorge auf den aktuellen Stand bringen
Complete every check-up due this year|Alle Untersuchungen dieses Jahres erledigen
# breathing|Breathing|Atmung|air|health
Breathe slowly for three minutes|Drei Minuten langsam atmen
Breathe through your nose on a walk|Bei einem Spaziergang durch die Nase atmen
Practise box breathing for five minutes|Fünf Minuten Box-Atmung üben
Use a breathing break in a tense moment|In einem angespannten Moment eine Atempause machen
Practise for 15 minutes without a break|15 Minuten ohne Pause üben
Learn three breathing techniques|Drei Atemtechniken lernen
Practise every day for a week|Eine Woche täglich üben
Make a daily breathing break automatic|Die tägliche Atempause zur Gewohnheit machen
# skincare|Skincare|Hautpflege|face|health
Use sun protection|Sonnenschutz auftragen
Clean your face before bed|Vor dem Schlafen das Gesicht reinigen
Do your full evening routine|Die ganze Abendroutine machen
Wash your pillowcase|Den Kissenbezug waschen
Keep morning and evening routine today|Heute Morgen- und Abendroutine einhalten
Find out your skin type|Deinen Hauttyp herausfinden
Build a routine with three products|Eine Routine mit drei Produkten aufbauen
Keep your routine for a month|Deine Routine einen Monat halten
# porn_free|Porn-Free|Pornofrei|shield|health|s
Leave your phone outside the bedroom|Das Handy außerhalb des Schlafzimmers lassen
Write down one trigger|Einen Auslöser aufschreiben
Replace an urge with movement|Einen Impuls durch Bewegung ersetzen
Block one source|Eine Quelle sperren
Stay free all day|Den ganzen Tag frei bleiben
Write down your personal reason|Deinen persönlichen Grund aufschreiben
Stay free for one week|Eine Woche frei bleiben
Stay free for one month|Einen Monat frei bleiben
# meditation|Meditation|Meditation|yoga|mind
Sit quietly for three minutes|Drei Minuten still sitzen
Take ten conscious breaths|Zehn bewusste Atemzüge nehmen
Meditate for ten minutes|Zehn Minuten meditieren
Do a body scan|Einen Bodyscan machen
Meditate for 25 minutes|25 Minuten meditieren
Set up a fixed place|Einen festen Platz einrichten
Meditate on seven days in a row|Sieben Tage in Folge meditieren
Meditate 30 minutes without guidance|30 Minuten ohne Anleitung meditieren
# journaling|Journaling|Tagebuch schreiben|journal|mind
Write three sentences about today|Drei Sätze über heute schreiben
Note one thing you learned|Eine Sache notieren, die du gelernt hast
Fill a whole page|Eine ganze Seite füllen
Answer one honest question in writing|Eine ehrliche Frage schriftlich beantworten
Review your week in writing|Deine Woche schriftlich auswerten
Find a format that suits you|Ein Format finden, das zu dir passt
Write on ten days|An zehn Tagen schreiben
Fill your first notebook|Dein erstes Heft füllen
# gratitude|Gratitude|Dankbarkeit|heart|mind
Write down three good things|Drei gute Dinge aufschreiben
Say thank you on purpose|Dich bewusst bedanken
Send someone a thank-you message|Jemandem eine Dankesnachricht schicken
Find something good in a hard moment|In einem schweren Moment etwas Gutes finden
Write a letter of thanks|Einen Dankesbrief schreiben
Start a gratitude list|Eine Dankbarkeitsliste beginnen
Collect 50 good things|50 gute Dinge sammeln
Thank a person who shaped you|Einem prägenden Menschen danken
# focus|Focus|Konzentration|target|mind
Clear your desk before you start|Vor dem Start den Schreibtisch frei räumen
Work 15 minutes without your phone|15 Minuten ohne Handy arbeiten
Finish one 45-minute focus block|Einen 45-Minuten-Fokusblock schaffen
Finish the hardest task first|Die schwerste Aufgabe zuerst erledigen
Finish three focus blocks in one day|Drei Fokusblöcke an einem Tag schaffen
Turn off all notifications you do not need|Alle unnötigen Benachrichtigungen abschalten
Find your best time of day for deep work|Deine beste Zeit für konzentriertes Arbeiten finden
Finish a project that has been waiting|Ein liegen gebliebenes Projekt abschließen
# confidence|Confidence|Selbstvertrauen|star|mind
Write down one thing you did well|Eine Sache aufschreiben, die du gut gemacht hast
Stand tall for a whole conversation|Ein ganzes Gespräch aufrecht stehen
State your opinion in a group|In einer Gruppe deine Meinung sagen
Ask for something you want|Um etwas bitten, das du möchtest
Do something that makes you nervous|Etwas tun, das dich nervös macht
List your strengths with examples|Deine Stärken mit Beispielen auflisten
Say no without an excuse|Ohne Ausrede Nein sagen
Do something you would have avoided a year ago|Etwas tun, das du vor einem Jahr vermieden hättest
# discipline|Self-Discipline|Selbstdisziplin|check|mind
Make your bed|Dein Bett machen
Start a task within five seconds|Eine Aufgabe sofort beginnen
Do one thing you keep putting off|Eine aufgeschobene Sache erledigen
Keep a promise to yourself|Ein Versprechen an dich selbst halten
Stick to your whole plan for the day|Den ganzen Tagesplan einhalten
Choose three rules for yourself|Drei eigene Regeln festlegen
Keep one rule for 14 days|Eine Regel 14 Tage einhalten
Complete a 30-day challenge|Eine 30-Tage-Challenge schaffen
# morning|Morning Routine|Morgenroutine|sunrise|mind
Get up without snoozing|Ohne Schlummertaste aufstehen
Open the window and breathe|Das Fenster öffnen und durchatmen
Stay off your phone for 30 minutes|30 Minuten nicht aufs Handy schauen
Plan your day on paper|Deinen Tag auf Papier planen
Complete your whole morning routine|Die ganze Morgenroutine schaffen
Write down a routine that fits your life|Eine Routine aufschreiben, die zu dir passt
Keep it for five mornings|Fünf Morgen durchhalten
Keep it for 30 mornings|30 Morgen durchhalten
# evening|Evening Routine|Abendroutine|night|mind
Lay out your things for tomorrow|Deine Sachen für morgen bereitlegen
Tidy one surface|Eine Fläche aufräumen
Write down tomorrow's top three|Die drei wichtigsten Dinge für morgen notieren
Read instead of scrolling|Lesen statt scrollen
Spend the last hour without screens|Die letzte Stunde ohne Bildschirm verbringen
Define a fixed end of work|Einen festen Feierabend festlegen
Keep your routine for a week|Deine Routine eine Woche halten
Keep your routine for a month|Deine Routine einen Monat halten
# screen_time|Less Screen Time|Weniger Bildschirmzeit|phone|mind
Put your phone in another room for an hour|Das Handy eine Stunde in ein anderes Zimmer legen
Delete one app you do not need|Eine unnötige App löschen
Spend a meal and a trip without your phone|Eine Mahlzeit und einen Weg ohne Handy verbringen
Set a limit for one app|Ein Limit für eine App setzen
Spend a whole evening offline|Einen ganzen Abend offline verbringen
Write down your average screen time|Deine durchschnittliche Bildschirmzeit notieren
Cut your average by a quarter|Deinen Schnitt um ein Viertel senken
Spend a full day offline|Einen ganzen Tag offline verbringen
# faith|Faith & Meaning|Glaube & Sinn|candle|mind|s
Take five quiet minutes|Fünf stille Minuten nehmen
Read a short text that matters to you|Einen kurzen Text lesen, der dir wichtig ist
Reflect on one big question|Über eine große Frage nachdenken
Do something for others from conviction|Aus Überzeugung etwas für andere tun
Join your community|An deiner Gemeinschaft teilnehmen
Write down what gives you meaning|Aufschreiben, was dir Sinn gibt
Talk to someone about your beliefs|Mit jemandem über deine Überzeugungen sprechen
Finish a longer work you wanted to read|Ein größeres Werk lesen, das du lesen wolltest
# reading|Reading|Lesen|book|learn
Read five pages|Fünf Seiten lesen
Carry a book with you today|Heute ein Buch dabeihaben
Read for 30 minutes|30 Minuten lesen
Read a chapter and note one idea|Ein Kapitel lesen und einen Gedanken notieren
Read for an hour without your phone|Eine Stunde ohne Handy lesen
Make a list of ten books|Eine Liste mit zehn Büchern machen
Finish a book|Ein Buch beenden
Finish twelve books|Zwölf Bücher beenden
# maths|Maths|Mathe|calculate|learn
Solve five mental arithmetic tasks|Fünf Kopfrechenaufgaben lösen
Repeat one formula|Eine Formel wiederholen
Solve a page of exercises|Eine Seite Übungen lösen
Explain one topic in your own words|Ein Thema in eigenen Worten erklären
Solve a problem you could not do before|Eine Aufgabe lösen, die du vorher nicht konntest
Find your three biggest gaps|Deine drei größten Lücken finden
Close one of those gaps|Eine dieser Lücken schließen
Complete a full practice exam|Eine ganze Übungsprüfung bearbeiten
# history|History|Geschichte|history|learn
Read about one event|Über ein Ereignis lesen
Look up the story of a place near you|Die Geschichte eines Ortes in deiner Nähe nachlesen
Watch a documentary|Eine Dokumentation ansehen
Compare two sources on one topic|Zwei Quellen zu einem Thema vergleichen
Read a longer text and summarise it|Einen längeren Text lesen und zusammenfassen
Draw a timeline of one era|Einen Zeitstrahl zu einer Epoche zeichnen
Visit a museum or memorial|Ein Museum oder eine Gedenkstätte besuchen
Finish a book about one era|Ein Buch über eine Epoche beenden
# science|Science|Naturwissenschaft|science|learn
Read one science article|Einen wissenschaftlichen Artikel lesen
Look up one thing you wonder about|Eine Frage nachschlagen, die dich beschäftigt
Watch a lecture|Eine Vorlesung ansehen
Explain an experiment to someone|Jemandem ein Experiment erklären
Try an experiment at home|Zu Hause ein Experiment ausprobieren
Choose a field to explore|Ein Gebiet auswählen
Finish an online course|Einen Onlinekurs beenden
Give a short talk on your field|Einen kurzen Vortrag über dein Gebiet halten
# memory|Memory|Gedächtnis|brain|learn
Learn three new names|Dir drei neue Namen merken
Recall yesterday in detail|Den gestrigen Tag genau erinnern
Review flashcards for 15 minutes|15 Minuten Karteikarten wiederholen
Memorise a short poem or list|Ein kurzes Gedicht oder eine Liste auswendig lernen
Memorise 20 items with a memory palace|20 Begriffe mit der Loci-Methode merken
Learn the memory palace technique|Die Loci-Methode lernen
Learn ten phone numbers by heart|Zehn Telefonnummern auswendig lernen
Give a talk without notes|Einen Vortrag ohne Notizen halten
# exams|School & Exams|Schule & Prüfungen|school|learn
Pack your materials for tomorrow|Deine Unterlagen für morgen packen
Review today's notes|Die heutigen Notizen wiederholen
Study for 45 minutes|45 Minuten lernen
Test yourself without looking|Dich selbst abfragen, ohne nachzusehen
Work through a past exam|Eine alte Prüfung durcharbeiten
Make a study plan up to the exam|Einen Lernplan bis zur Prüfung machen
Stay on plan for two weeks|Zwei Wochen im Plan bleiben
Pass the exam|Die Prüfung bestehen
# chess|Chess|Schach|chess|learn
Solve five tactics puzzles|Fünf Taktikaufgaben lösen
Review one opening line|Eine Eröffnungsvariante wiederholen
Play a slow game|Eine langsame Partie spielen
Analyse a game you lost|Eine verlorene Partie analysieren
Play three games and analyse each|Drei Partien spielen und jede analysieren
Learn the basic checkmates|Die Grundmatts lernen
Learn one opening for each colour|Für jede Farbe eine Eröffnung lernen
Play in a tournament or club|In einem Turnier oder Verein spielen
# coding|Coding|Programmieren|code|learn
Read code for 15 minutes|15 Minuten Code lesen
Solve one small exercise|Eine kleine Übung lösen
Code for 45 minutes|45 Minuten programmieren
Fix a bug and note the cause|Einen Fehler beheben und die Ursache notieren
Finish one feature of your project|Eine Funktion deines Projekts fertigstellen
Set up your tools and write a first program|Werkzeuge einrichten und ein erstes Programm schreiben
Publish a small project|Ein kleines Projekt veröffentlichen
Build something that others use|Etwas bauen, das andere benutzen
# money|Money|Geld|money|work
Write down today's spending|Die heutigen Ausgaben notieren
Wait a day before one purchase|Vor einem Kauf einen Tag warten
Move an amount to savings|Einen Betrag zur Seite legen
Check one contract or subscription|Einen Vertrag oder ein Abo prüfen
Review your whole month|Deinen ganzen Monat auswerten
Make a budget|Ein Budget aufstellen
Cancel or improve one contract|Einen Vertrag kündigen oder verbessern
Save three months of expenses|Drei Monatsausgaben ansparen
# investing|Investing Basics|Grundlagen Geldanlage|chart|work
Look up one financial term|Einen Finanzbegriff nachschlagen
Read one article about investing|Einen Artikel über Geldanlage lesen
Learn how costs affect returns|Lernen, wie Kosten die Rendite beeinflussen
Compare two products on paper|Zwei Produkte auf dem Papier vergleichen
Write down your goals, time frame and risk|Ziele, Zeitraum und Risiko aufschreiben
Explain diversification to someone|Jemandem Risikostreuung erklären
Read a book about investing|Ein Buch über Geldanlage lesen
Make an informed plan of your own|Einen eigenen, gut begründeten Plan machen
# career|Career|Karriere|work|work
Note one result from today|Ein Ergebnis von heute notieren
Read about your field for 15 minutes|15 Minuten über dein Fachgebiet lesen
Ask a colleague for feedback|Um Feedback bitten
Learn a skill for an hour|Eine Stunde eine Fähigkeit lernen
Take on a task outside your routine|Eine Aufgabe außerhalb deiner Routine übernehmen
Define your next career step|Deinen nächsten Karriereschritt festlegen
Finish a course or certificate|Einen Kurs oder ein Zertifikat abschließen
Have a development talk with your manager|Ein Entwicklungsgespräch führen
# job_search|Find a Job|Jobsuche|search|work
Save two interesting openings|Zwei interessante Stellen speichern
Improve one line of your CV|Eine Zeile im Lebenslauf verbessern
Write one tailored application|Eine passende Bewerbung schreiben
Practise three interview questions|Drei Fragen fürs Gespräch üben
Send three applications in one day|Drei Bewerbungen an einem Tag abschicken
Finish a CV you are happy with|Einen Lebenslauf fertigstellen, der dir gefällt
Get invited to an interview|Zu einem Gespräch eingeladen werden
Sign a contract|Einen Vertrag unterschreiben
# business|Own Business|Eigenes Unternehmen|store|work
Write down one idea|Eine Idee aufschreiben
Learn from one competitor|Von einem Mitbewerber lernen
Talk to a possible customer|Mit einem möglichen Kunden sprechen
Improve one part of your offer|Einen Teil deines Angebots verbessern
Work two hours on your business|Zwei Stunden an deinem Unternehmen arbeiten
Describe your offer in one sentence|Dein Angebot in einem Satz beschreiben
Win your first paying customer|Den ersten zahlenden Kunden gewinnen
Make a profit in one month|In einem Monat Gewinn machen
# productivity|Productivity|Produktivität|check|work
Choose your top three for today|Die drei wichtigsten Dinge für heute wählen
Finish a two-minute task right away|Eine Zwei-Minuten-Aufgabe sofort erledigen
Empty your inbox|Dein Postfach leeren
Block time for one task|Zeit für eine Aufgabe blockieren
Do a full weekly review|Einen vollständigen Wochenrückblick machen
Collect all tasks in one place|Alle Aufgaben an einem Ort sammeln
Do four weekly reviews|Vier Wochenrückblicke machen
Complete a goal you set for the quarter|Ein Quartalsziel erreichen
# speaking|Public Speaking|Vor Menschen sprechen|mic|work
Read one page aloud|Eine Seite laut vorlesen
Speak one minute without filler words|Eine Minute ohne Füllwörter sprechen
Record and review a short talk|Einen kurzen Vortrag aufnehmen und ansehen
Speak up in a meeting or class|Dich in einer Besprechung oder im Unterricht melden
Rehearse a talk three times|Einen Vortrag dreimal proben
Give a five-minute talk to a friend|Vor einer vertrauten Person fünf Minuten sprechen
Speak in front of ten people|Vor zehn Menschen sprechen
Give a talk to people you do not know|Vor Unbekannten einen Vortrag halten
# networking|Networking|Netzwerken|people|work
Reply to one open message|Eine offene Nachricht beantworten
Congratulate someone|Jemandem gratulieren
Get in touch with an old contact|Einen alten Kontakt anschreiben
Introduce two people to each other|Zwei Menschen miteinander bekannt machen
Meet someone new for coffee|Jemand Neues auf einen Kaffee treffen
Update your profile|Dein Profil aktualisieren
Go to an event in your field|Eine Veranstaltung deiner Branche besuchen
Organise a meet-up|Ein Treffen organisieren
# writing|Writing|Schreiben|pen|create
Write 100 words|100 Wörter schreiben
Note one idea for a text|Eine Textidee notieren
Write for 30 minutes|30 Minuten schreiben
Revise one page|Eine Seite überarbeiten
Write 1,000 words|1.000 Wörter schreiben
Finish a short text|Einen kurzen Text beenden
Show a text to someone|Jemandem einen Text zeigen
Publish a text|Einen Text veröffentlichen
# drawing|Drawing|Zeichnen|pen|create
Draw for five minutes|Fünf Minuten zeichnen
Sketch an object near you|Einen Gegenstand in deiner Nähe skizzieren
Draw from a reference for 30 minutes|30 Minuten nach Vorlage zeichnen
Practise light and shadow|Licht und Schatten üben
Finish a detailed drawing|Eine detaillierte Zeichnung fertigstellen
Fill ten pages of a sketchbook|Zehn Seiten eines Skizzenbuchs füllen
Draw a portrait|Ein Porträt zeichnen
Fill a whole sketchbook|Ein ganzes Skizzenbuch füllen
# painting|Painting|Malen|paint|create
Mix five shades of one colour|Fünf Töne einer Farbe mischen
Look closely at one painting|Ein Gemälde genau betrachten
Paint for 30 minutes|30 Minuten malen
Copy part of a work you admire|Einen Ausschnitt eines Vorbilds nachmalen
Finish a small painting|Ein kleines Bild fertigstellen
Find your favourite medium|Dein liebstes Material finden
Finish a series of three paintings|Eine Serie aus drei Bildern beenden
Hang up or give away a painting|Ein Bild aufhängen oder verschenken
# photography|Photography|Fotografie|camera|create
Take one photo on purpose|Ein Foto bewusst aufnehmen
Photograph one object from five angles|Ein Motiv aus fünf Winkeln fotografieren
Go on a 30-minute photo walk|30 Minuten auf Fototour gehen
Edit three photos|Drei Fotos bearbeiten
Shoot and edit a small series|Eine kleine Serie aufnehmen und bearbeiten
Use your camera in manual mode|Die Kamera im manuellen Modus benutzen
Choose your ten best photos|Deine zehn besten Fotos auswählen
Print or exhibit your photos|Deine Fotos drucken oder ausstellen
# video|Video & Film|Video & Film|video|create
Film one ten-second shot|Eine Zehn-Sekunden-Einstellung filmen
Study one scene you like|Eine Lieblingsszene untersuchen
Edit for 45 minutes|45 Minuten schneiden
Write a short script|Ein kurzes Skript schreiben
Film a complete scene|Eine ganze Szene drehen
Finish a one-minute film|Einen Ein-Minuten-Film fertigstellen
Publish a video|Ein Video veröffentlichen
Publish ten videos|Zehn Videos veröffentlichen
# producing|Music Production|Musikproduktion|music|create
Listen closely to one track|Einen Song genau anhören
Save one new sound|Einen neuen Sound speichern
Build a loop|Einen Loop bauen
Mix for 30 minutes|30 Minuten mischen
Arrange a whole track|Einen ganzen Song arrangieren
Finish your first track|Deinen ersten Song fertigstellen
Get feedback from another musician|Feedback von einem anderen Musiker holen
Release a track|Einen Song veröffentlichen
# crafts|Crafts & Making|Basteln & Werken|tools|create
Sort your tools and material|Werkzeug und Material sortieren
Sketch one project|Ein Projekt skizzieren
Work on a piece for an hour|Eine Stunde an einem Stück arbeiten
Learn one new technique|Eine neue Technik lernen
Finish one stage of a project|Einen Projektabschnitt fertigstellen
Finish a small piece|Ein kleines Stück fertigstellen
Make a gift yourself|Ein Geschenk selbst machen
Finish a project that takes several weeks|Ein mehrwöchiges Projekt abschließen
# design|Design|Design|palette|create
Collect three good examples|Drei gute Beispiele sammeln
Describe why one design works|Beschreiben, warum ein Design funktioniert
Design for 45 minutes|45 Minuten gestalten
Rebuild a layout you like|Ein gutes Layout nachbauen
Redesign one everyday object or screen|Einen Alltagsgegenstand oder Screen neu gestalten
Learn the basics of type and grids|Grundlagen zu Schrift und Raster lernen
Finish a design for someone else|Ein Design für jemand anderen fertigstellen
Build a portfolio of five works|Ein Portfolio mit fünf Arbeiten aufbauen
# cooking|Cooking|Kochen|food|home
Prepare a simple dish|Ein einfaches Gericht zubereiten
Taste and season on purpose|Bewusst abschmecken
Cook a recipe you do not know|Ein unbekanntes Rezept kochen
Cook without a recipe|Ohne Rezept kochen
Cook a meal with three parts|Ein Essen mit drei Komponenten kochen
Sharpen and use a knife safely|Ein Messer sicher schärfen und benutzen
Cook for friends|Für Freunde kochen
Cook a three-course menu|Ein Drei-Gänge-Menü kochen
# baking|Baking|Backen|cake|home
Weigh all ingredients before you start|Vor dem Start alle Zutaten abwiegen
Bake something simple|Etwas Einfaches backen
Try a new recipe|Ein neues Rezept ausprobieren
Make a dough from scratch|Einen Teig selbst machen
Bake a loaf of bread|Ein Brot backen
Keep a sourdough starter alive for a week|Einen Sauerteig eine Woche pflegen
Bake a cake for someone|Für jemanden einen Kuchen backen
Create your own recipe|Ein eigenes Rezept entwickeln
# tidy|Tidy Home|Ordnung zu Hause|clean|home
Tidy for five minutes|Fünf Minuten aufräumen
Leave the kitchen clean at night|Abends die Küche sauber hinterlassen
Clean one room|Ein Zimmer putzen
Sort one drawer|Eine Schublade sortieren
Deep-clean a room|Ein Zimmer gründlich putzen
Give every daily item a fixed place|Jedem Alltagsding einen festen Platz geben
Keep a cleaning plan for two weeks|Zwei Wochen einen Putzplan einhalten
Keep your home guest-ready for a month|Einen Monat spontanen Besuch empfangen können
# declutter|Declutter|Ausmisten|box|home
Let go of one thing|Eine Sache loslassen
Delete 50 old photos or files|50 alte Fotos oder Dateien löschen
Sort through one shelf|Ein Regal durchsehen
Sell or donate three things|Drei Dinge verkaufen oder spenden
Clear out a wardrobe|Einen Kleiderschrank ausmisten
Finish one whole room|Einen ganzen Raum abschließen
Let go of 100 things|100 Dinge loslassen
Live a month without a new non-essential|Einen Monat nichts Unnötiges kaufen
# gardening|Gardening|Gärtnern|plant|home
Water and check your plants|Deine Pflanzen gießen und prüfen
Remove weeds for ten minutes|Zehn Minuten Unkraut jäten
Plant or sow something|Etwas pflanzen oder säen
Prune or repot a plant|Eine Pflanze schneiden oder umtopfen
Work in the garden for two hours|Zwei Stunden im Garten arbeiten
Make a planting plan|Einen Pflanzplan machen
Harvest something you grew|Etwas Selbstgezogenes ernten
Keep your plants thriving for a season|Deine Pflanzen eine Saison lang pflegen
# diy|DIY & Repairs|Heimwerken|tools|home
Tighten or oil one thing|Eine Sache festziehen oder ölen
Learn how one tool works|Lernen, wie ein Werkzeug funktioniert
Repair something small|Etwas Kleines reparieren
Prepare the next project|Das nächste Projekt vorbereiten
Finish a repair you have put off|Eine aufgeschobene Reparatur erledigen
Put together a basic tool kit|Ein Grundwerkzeug-Set zusammenstellen
Renovate one corner|Eine Ecke renovieren
Build a piece of furniture|Ein Möbelstück bauen
# sustainability|Live Sustainably|Nachhaltig leben|eco|home
Avoid one piece of packaging|Eine Verpackung vermeiden
Switch off standby devices|Standby-Geräte ausschalten
Eat plant-based for a day|Einen Tag pflanzlich essen
Repair instead of buying new|Reparieren statt neu kaufen
Make every trip today without a car|Heute alle Wege ohne Auto erledigen
Estimate your footprint|Deinen Fußabdruck schätzen
Change three habits for good|Drei Gewohnheiten dauerhaft ändern
Win over someone else|Jemand anderen dafür gewinnen
# dog|Dog Training|Hundetraining|pet|home
Practise one command for five minutes|Fünf Minuten ein Kommando üben
Play together for ten minutes|Zehn Minuten zusammen spielen
Train on a walk|Auf einem Spaziergang trainieren
Practise staying calm near a distraction|Ruhe bei Ablenkung üben
Walk a new route for an hour|Eine Stunde eine neue Strecke gehen
Teach a reliable recall|Einen zuverlässigen Rückruf aufbauen
Walk on a loose lead for a whole round|Eine ganze Runde an lockerer Leine gehen
Teach five tricks|Fünf Tricks beibringen
# friends|Friendships|Freundschaften|people|social
Write to a friend|Einer befreundeten Person schreiben
Ask a real question and listen|Eine echte Frage stellen und zuhören
Call someone|Jemanden anrufen
Suggest a meeting|Ein Treffen vorschlagen
Spend an evening with friends|Einen Abend mit Freunden verbringen
Note the birthdays that matter|Wichtige Geburtstage notieren
Revive an old friendship|Eine alte Freundschaft wiederbeleben
Plan a trip with friends|Einen Ausflug mit Freunden planen
# partner|Relationship|Partnerschaft|heart|social
Give an honest compliment|Ein ehrliches Kompliment machen
Put your phone away during a conversation|Bei einem Gespräch das Handy weglegen
Take over a chore unasked|Ungefragt eine Aufgabe übernehmen
Plan time for two|Zeit zu zweit planen
Talk openly about a need|Offen über ein Bedürfnis sprechen
Find out what makes the other feel loved|Herausfinden, wodurch sich der andere geliebt fühlt
Start a weekly ritual|Ein wöchentliches Ritual beginnen
Solve a recurring conflict together|Einen wiederkehrenden Konflikt gemeinsam lösen
# family|Family|Familie|home|social
Ask a family member about their day|Ein Familienmitglied nach dem Tag fragen
Help with one thing at home|Zu Hause bei einer Sache helfen
Eat together without screens|Ohne Bildschirme zusammen essen
Call a relative|Verwandte anrufen
Spend half a day together|Einen halben Tag zusammen verbringen
Start a family ritual|Ein Familienritual beginnen
Ask an older relative for their story|Ältere Verwandte nach ihrer Geschichte fragen
Plan a family celebration or trip|Ein Familienfest oder einen Ausflug planen
# parenting|Parenting|Elternsein|child|social
Play for ten undivided minutes|Zehn Minuten ungeteilt spielen
Read something aloud|Etwas vorlesen
Stay calm in a difficult moment|In einem schwierigen Moment ruhig bleiben
Let your child help with a task|Dein Kind bei einer Aufgabe helfen lassen
Spend an afternoon your child has planned|Einen Nachmittag nach Plan deines Kindes verbringen
Agree on three family rules together|Drei Familienregeln gemeinsam vereinbaren
Keep a weekly one-on-one time|Eine wöchentliche Zeit zu zweit einhalten
Teach your child a skill|Deinem Kind eine Fähigkeit beibringen
# listening|Good Listening|Gut zuhören|ear|social
Let someone finish speaking|Jemanden ausreden lassen
Ask one follow-up question|Eine Nachfrage stellen
Sum up what the other person said|Zusammenfassen, was die andere Person gesagt hat
Listen without giving advice|Zuhören, ohne Ratschläge zu geben
Have an hour-long conversation without your phone|Eine Stunde ohne Handy miteinander reden
Learn the basics of active listening|Grundlagen des aktiven Zuhörens lernen
Resolve a misunderstanding|Ein Missverständnis klären
Be the person someone turns to|Die Person sein, an die sich jemand wendet
# dating|Dating|Dating|favorite|social
Smile at someone or say hello|Jemanden anlächeln oder grüßen
Write an honest line about yourself|Einen ehrlichen Satz über dich schreiben
Start a conversation|Ein Gespräch beginnen
Go somewhere you can meet people|An einen Ort gehen, wo du Menschen triffst
Ask someone out|Jemanden nach einem Treffen fragen
Know what you are looking for|Wissen, wonach du suchst
Go on a first date|Auf ein erstes Date gehen
Say openly what you want|Offen sagen, was du willst
# kindness|Kindness|Freundlichkeit|volunteer|social
Hold the door or let someone go first|Die Tür aufhalten oder jemanden vorlassen
Give a sincere compliment|Ein ehrliches Kompliment machen
Help someone without being asked|Jemandem ungefragt helfen
Surprise someone|Jemanden überraschen
Give an hour of your time|Eine Stunde deiner Zeit schenken
Do a good deed on five days|An fünf Tagen etwas Gutes tun
Volunteer once|Einmal ehrenamtlich helfen
Help regularly for two months|Zwei Monate regelmäßig helfen
# style|Style|Stil|clothes|social
Choose tomorrow's outfit tonight|Das Outfit für morgen heute wählen
Care for one pair of shoes|Ein Paar Schuhe pflegen
Try a new combination|Eine neue Kombination ausprobieren
Iron or mend one piece|Ein Teil bügeln oder flicken
Go through your whole wardrobe|Den ganzen Kleiderschrank durchgehen
Define your colours and favourites|Deine Farben und Lieblingsteile festlegen
Put together ten outfits|Zehn Outfits zusammenstellen
Build a wardrobe where everything fits|Einen Schrank haben, in dem alles passt
# travel|Travel|Reisen|travel|explore
Save one place for later|Einen Ort für später speichern
Learn three phrases for your destination|Drei Sätze für dein Reiseziel lernen
Plan one part of a trip|Einen Teil einer Reise planen
Explore a part of town you do not know|Einen unbekannten Stadtteil erkunden
Take a day trip|Einen Tagesausflug machen
Set a budget and date for a trip|Budget und Datum einer Reise festlegen
Travel somewhere alone|Allein irgendwohin reisen
Visit a country that is new to you|Ein für dich neues Land besuchen
# nature|Nature|Natur|park|explore
Spend 15 minutes in green surroundings|15 Minuten im Grünen verbringen
Identify one plant or bird|Eine Pflanze oder einen Vogel bestimmen
Walk in the woods or a park|Im Wald oder Park spazieren
Watch a sunrise or sunset|Einen Sonnenauf- oder -untergang ansehen
Spend half a day in nature|Einen halben Tag in der Natur verbringen
Recognise ten species|Zehn Arten erkennen
Sleep one night outdoors|Eine Nacht draußen schlafen
Experience one place in all four seasons|Einen Ort in allen vier Jahreszeiten erleben
# astronomy|Astronomy|Astronomie|space|explore
Find the moon or a planet|Den Mond oder einen Planeten finden
Read about one object in the sky|Über ein Himmelsobjekt lesen
Identify a constellation|Ein Sternbild bestimmen
Watch the sky for 30 minutes|30 Minuten den Himmel beobachten
Observe from a truly dark place|An einem wirklich dunklen Ort beobachten
Recognise ten constellations|Zehn Sternbilder erkennen
Look through a telescope|Durch ein Teleskop schauen
Watch a meteor shower or eclipse|Einen Sternschnuppenregen oder eine Finsternis sehen
''';

/// Areas that share one set of practices. `{en}` and `{de}` are replaced.
const languageAreas =
    'english|English|Englisch;spanish|Spanish|Spanisch;french|French|Französisch;german|German|Deutsch;italian|Italian|Italienisch;portuguese|Portuguese|Portugiesisch;dutch|Dutch|Niederländisch;swedish|Swedish|Schwedisch;polish|Polish|Polnisch;turkish|Turkish|Türkisch;japanese|Japanese|Japanisch;korean|Korean|Koreanisch;mandarin|Mandarin|Mandarin;arabic|Arabic|Arabisch';
const languageTemplate = '''
Learn ten {en} words|Zehn Wörter auf {de} lernen
Listen to {en} for ten minutes|Zehn Minuten {de} hören
Study {en} for 25 minutes|25 Minuten {de} lernen
Write five sentences in {en}|Fünf Sätze auf {de} schreiben
Speak {en} with someone for 15 minutes|15 Minuten mit jemandem {de} sprechen
Introduce yourself in {en}|Dich auf {de} vorstellen
Hold a ten-minute conversation in {en}|Zehn Minuten ein Gespräch auf {de} führen
Finish a book or series in {en}|Ein Buch oder eine Serie auf {de} beenden
''';

const instrumentAreas =
    'guitar|Guitar|Gitarre;piano|Piano|Klavier;drums|Drums|Schlagzeug;violin|Violin|Geige;bass|Bass|Bass;ukulele|Ukulele|Ukulele;singing|Singing|Gesang';
const instrumentTemplate = '''
Warm up for five minutes|Fünf Minuten einspielen oder einsingen
Listen to a piece and follow one part|Ein Stück hören und einer Stimme folgen
Practise for 25 minutes|25 Minuten üben
Work on one difficult passage slowly|Eine schwierige Stelle langsam üben
Play or sing a whole piece through|Ein ganzes Stück durchspielen oder durchsingen
Learn your first complete piece|Dein erstes ganzes Stück lernen
Perform for one person|Vor einer Person auftreten
Know five pieces by heart|Fünf Stücke auswendig können
''';

const sportAreas =
    'football|Football|Fußball;basketball|Basketball|Basketball;volleyball|Volleyball|Volleyball;tennis|Tennis|Tennis;table_tennis|Table Tennis|Tischtennis;badminton|Badminton|Badminton';
const sportTemplate = '''
Warm up and stretch for ten minutes|Zehn Minuten aufwärmen und dehnen
Practise one basic move|Eine Grundtechnik üben
Train technique for 30 minutes|30 Minuten Technik trainieren
Work on speed or endurance|An Tempo oder Ausdauer arbeiten
Play a full match|Ein ganzes Spiel bestreiten
Find a team, partner or group|Ein Team, eine Person oder Gruppe finden
Play every week for a month|Einen Monat lang jede Woche spielen
Take part in a tournament or league match|An einem Turnier oder Ligaspiel teilnehmen
''';

/// Weekly challenges, one per calendar week.
const challengeSource = '''
Make someone laugh|Jemanden zum Lachen bringen
Try a food you have never eaten|Etwas essen, das du noch nie probiert hast
Spend one evening without any screen|Einen Abend ganz ohne Bildschirm verbringen
Finish something you started long ago|Etwas lange Begonnenes zu Ende bringen
Visit a place in your town for the first time|Einen Ort in deiner Stadt zum ersten Mal besuchen
Write a letter by hand|Einen Brief mit der Hand schreiben
Get up early and watch the sunrise|Früh aufstehen und den Sonnenaufgang ansehen
Give something away that you no longer need|Etwas verschenken, das du nicht mehr brauchst
Learn something from someone younger than you|Etwas von einer jüngeren Person lernen
Cook a dish from another country|Ein Gericht aus einem anderen Land kochen
Call someone you have not heard from in a year|Jemanden anrufen, von dem du ein Jahr nichts gehört hast
Do one thing you have been afraid to do|Eine Sache tun, vor der du dich gedrückt hast
Leave the house without your phone|Ohne Handy aus dem Haus gehen
Thank someone who rarely gets thanked|Jemandem danken, dem selten gedankt wird
Read a whole book chapter in one sitting|Ein ganzes Buchkapitel am Stück lesen
Spend an hour doing nothing on purpose|Eine Stunde bewusst nichts tun
Repair something instead of replacing it|Etwas reparieren, statt es zu ersetzen
Talk to someone you do not know|Mit einer unbekannten Person sprechen
Plan a day that is only for you|Einen Tag nur für dich planen
Take a photo every day this week|Diese Woche jeden Tag ein Foto machen
Teach someone something you know|Jemandem etwas beibringen, das du kannst
Walk a route you have never walked|Einen Weg gehen, den du noch nie gegangen bist
Write down ten things you are proud of|Zehn Dinge aufschreiben, auf die du stolz bist
Plan a meal for people you like|Ein Essen für Menschen planen, die du magst
Memorise a poem or song|Ein Gedicht oder Lied auswendig lernen
Forgive a small thing for good|Eine kleine Sache endgültig verzeihen
''';
