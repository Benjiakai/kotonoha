# Scene (topic) vocabulary. Each scene: (id, zh, en, SF Symbol, level for new words, lines)
# line: word|reading|中文|English
SCENES = [
("food","饮食·餐厅","Food & dining","fork.knife","N4","""
食べ物|たべもの|食物|food
飲み物|のみもの|饮料|drink
朝ご飯|あさごはん|早饭|breakfast
昼ご飯|ひるごはん|午饭|lunch
晩ご飯|ばんごはん|晚饭|dinner
お弁当|おべんとう|便当|boxed lunch
ご飯|ごはん|米饭；饭|rice; meal
パン|パン|面包|bread
肉|にく|肉|meat
牛肉|ぎゅうにく|牛肉|beef
豚肉|ぶたにく|猪肉|pork
鶏肉|とりにく|鸡肉|chicken
魚|さかな|鱼|fish
卵|たまご|鸡蛋|egg
野菜|やさい|蔬菜|vegetables
果物|くだもの|水果|fruit
牛乳|ぎゅうにゅう|牛奶|milk
お茶|おちゃ|茶|tea
水|みず|水|water
お湯|おゆ|热水|hot water
砂糖|さとう|糖|sugar
塩|しお|盐|salt
醤油|しょうゆ|酱油|soy sauce
味|あじ|味道|taste
甘い|あまい|甜|sweet
辛い|からい|辣；咸|spicy
苦い|にがい|苦|bitter
酸っぱい|すっぱい|酸|sour
おいしい|おいしい|好吃|delicious
まずい|まずい|难吃|bad-tasting
お腹が空く|おなかがすく|肚子饿|get hungry
喉が渇く|のどがかわく|口渴|get thirsty
注文|ちゅうもん|点菜；订购|order
メニュー|メニュー|菜单|menu
予約|よやく|预约|reservation
会計|かいけい|结账|bill, checkout
お箸|おはし|筷子|chopsticks
お皿|おさら|盘子|plate
茶碗|ちゃわん|饭碗|rice bowl
料理|りょうり|菜；做饭|cooking; dish
焼く|やく|烤；煎|grill, bake
煮る|にる|煮；炖|simmer
炒める|いためる|炒|stir-fry
切る|きる|切|cut
冷蔵庫|れいぞうこ|冰箱|refrigerator
電子レンジ|でんしレンジ|微波炉|microwave
食堂|しょくどう|食堂|cafeteria
居酒屋|いざかや|居酒屋|Japanese pub
コンビニ|コンビニ|便利店|convenience store
自炊|じすい|自己做饭|cooking for oneself
外食|がいしょく|在外面吃饭|eating out
アレルギー|アレルギー|过敏|allergy
いただきます|いただきます|我开动了|said before eating
ごちそうさまでした|ごちそうさまでした|谢谢款待（吃完）|said after eating
"""),
("shopping","购物·金钱","Shopping & money","bag","N4","""
買い物|かいもの|购物|shopping
店|みせ|店|shop
店員|てんいん|店员|shop assistant
値段|ねだん|价格|price
高い|たかい|贵；高|expensive; high
安い|やすい|便宜|cheap
割引|わりびき|打折|discount
セール|セール|促销|sale
お釣り|おつり|找零|change
現金|げんきん|现金|cash
クレジットカード|クレジットカード|信用卡|credit card
レシート|レシート|小票|receipt
領収書|りょうしゅうしょ|发票；收据|official receipt
袋|ふくろ|袋子|bag
財布|さいふ|钱包|wallet
円|えん|日元|yen
税込み|ぜいこみ|含税|tax included
試着|しちゃく|试穿|trying on
サイズ|サイズ|尺码|size
売り切れ|うりきれ|卖完|sold out
返品|へんぴん|退货|return (goods)
交換|こうかん|交换；换货|exchange
払う|はらう|支付|pay
売る|うる|卖|sell
買う|かう|买|buy
選ぶ|えらぶ|选择|choose
貯金|ちょきん|存钱|savings
節約|せつやく|节约|saving, economizing
無料|むりょう|免费|free of charge
有料|ゆうりょう|收费|paid
ポイントカード|ポイントカード|积分卡|point card
通販|つうはん|网购；邮购|mail order, online shopping
送料|そうりょう|运费|shipping fee
いくら|いくら|多少钱|how much
"""),
("transport","交通·问路","Transport & directions","tram","N4","""
駅|えき|车站|station
電車|でんしゃ|电车|train
地下鉄|ちかてつ|地铁|subway
新幹線|しんかんせん|新干线|bullet train
バス|バス|公交车|bus
バス停|バスてい|公交车站|bus stop
タクシー|タクシー|出租车|taxi
自転車|じてんしゃ|自行车|bicycle
飛行機|ひこうき|飞机|airplane
空港|くうこう|机场|airport
切符|きっぷ|车票|ticket
定期券|ていきけん|月票|commuter pass
乗る|のる|乘坐|ride, get on
降りる|おりる|下（车）|get off
乗り換える|のりかえる|换乘|transfer
改札|かいさつ|检票口|ticket gate
ホーム|ホーム|站台|platform
〜番線|ばんせん|……号站台|track number
出口|でぐち|出口|exit
入口|いりぐち|入口|entrance
運賃|うんちん|车费|fare
満員電車|まんいんでんしゃ|满员电车|packed train
遅れる|おくれる|晚点；迟到|be late
運転|うんてん|驾驶；运行|driving; operation
信号|しんごう|红绿灯|traffic light
交差点|こうさてん|十字路口|intersection
横断歩道|おうだんほどう|人行横道|crosswalk
道|みち|路|road, way
角|かど|拐角|corner
曲がる|まがる|拐弯|turn
まっすぐ|まっすぐ|一直|straight
右|みぎ|右|right
左|ひだり|左|left
近く|ちかく|附近|nearby
遠い|とおい|远|far
地図|ちず|地图|map
渋滞|じゅうたい|堵车|traffic jam
事故|じこ|事故|accident
駐車場|ちゅうしゃじょう|停车场|parking lot
片道|かたみち|单程|one way
往復|おうふく|往返|round trip
"""),
("home","住房·家务","Home & housing","house","N4","""
家|いえ|家；房子|house, home
部屋|へや|房间|room
アパート|アパート|公寓|apartment
寮|りょう|宿舍|dormitory
家賃|やちん|房租|rent
敷金|しききん|押金|security deposit
礼金|れいきん|礼金|key money
大家|おおや|房东|landlord
不動産屋|ふどうさんや|房产中介|real-estate agent
引っ越し|ひっこし|搬家|moving house
台所|だいどころ|厨房|kitchen
お風呂|おふろ|浴室；洗澡|bath
トイレ|トイレ|厕所|toilet
玄関|げんかん|玄关|entrance hall
窓|まど|窗户|window
ドア|ドア|门|door
鍵|かぎ|钥匙；锁|key, lock
階段|かいだん|楼梯|stairs
エレベーター|エレベーター|电梯|elevator
ベッド|ベッド|床|bed
布団|ふとん|被褥|futon
机|つくえ|桌子|desk
椅子|いす|椅子|chair
棚|たな|架子|shelf
エアコン|エアコン|空调|air conditioner
掃除|そうじ|打扫|cleaning
洗濯|せんたく|洗衣服|laundry
洗濯機|せんたくき|洗衣机|washing machine
ゴミ|ゴミ|垃圾|garbage
ゴミを出す|ゴミをだす|扔垃圾|put out the garbage
燃えるゴミ|もえるゴミ|可燃垃圾|burnable garbage
片付ける|かたづける|收拾|tidy up
電気代|でんきだい|电费|electricity bill
水道|すいどう|自来水|water supply
ガス|ガス|煤气|gas
近所|きんじょ|附近；邻居|neighbourhood
隣|となり|隔壁|next door
住所|じゅうしょ|地址|address
住む|すむ|居住|live (reside)
"""),
("campus","学校·校园","School & campus","graduationcap","N4","""
学校|がっこう|学校|school
大学|だいがく|大学|university
大学院|だいがくいん|研究生院|graduate school
専門学校|せんもんがっこう|专门学校|vocational school
日本語学校|にほんごがっこう|日语学校|Japanese language school
学生|がくせい|学生|student
留学生|りゅうがくせい|留学生|international student
先生|せんせい|老师|teacher
教授|きょうじゅ|教授|professor
先輩|せんぱい|前辈；学长|senior
後輩|こうはい|后辈；学弟妹|junior
同級生|どうきゅうせい|同学|classmate
授業|じゅぎょう|课|class, lesson
講義|こうぎ|讲课（大学）|lecture
教室|きょうしつ|教室|classroom
図書館|としょかん|图书馆|library
宿題|しゅくだい|作业|homework
課題|かだい|课题；作业|assignment
レポート|レポート|报告|report, paper
試験|しけん|考试|exam
テスト|テスト|测验|test
成績|せいせき|成绩|grades
単位|たんい|学分|credit
出席|しゅっせき|出席|attendance
欠席|けっせき|缺席|absence
遅刻|ちこく|迟到|being late
質問|しつもん|提问|question
答え|こたえ|答案|answer
復習|ふくしゅう|复习|review
予習|よしゅう|预习|preparation
教科書|きょうかしょ|教科书|textbook
辞書|じしょ|词典|dictionary
ノート|ノート|笔记本|notebook
専攻|せんこう|专业|major
学部|がくぶ|学院；系|faculty
ゼミ|ゼミ|研讨课|seminar
サークル|サークル|社团|club
奨学金|しょうがくきん|奖学金|scholarship
学費|がくひ|学费|tuition
入学|にゅうがく|入学|enrolment
卒業|そつぎょう|毕业|graduation
発表|はっぴょう|发表；报告|presentation
"""),
("health","医院·健康","Health & hospital","cross.case","N4","""
病院|びょういん|医院|hospital
医者|いしゃ|医生|doctor
看護師|かんごし|护士|nurse
患者|かんじゃ|患者|patient
病気|びょうき|病|illness
風邪|かぜ|感冒|cold
熱|ねつ|发烧|fever
咳|せき|咳嗽|cough
頭痛|ずつう|头疼|headache
お腹|おなか|肚子|stomach
痛い|いたい|疼|painful
気分が悪い|きぶんがわるい|不舒服|feel sick
けが|けが|受伤|injury
薬|くすり|药|medicine
薬局|やっきょく|药店|pharmacy
処方箋|しょほうせん|处方|prescription
診察|しんさつ|诊察|medical examination
受付|うけつけ|挂号处；前台|reception
保険証|ほけんしょう|保险证|health insurance card
予約|よやく|预约|appointment
入院|にゅういん|住院|hospitalization
退院|たいいん|出院|discharge
手術|しゅじゅつ|手术|surgery
救急車|きゅうきゅうしゃ|救护车|ambulance
健康|けんこう|健康|health
体調|たいちょう|身体状况|physical condition
睡眠|すいみん|睡眠|sleep
運動|うんどう|运动|exercise
ストレス|ストレス|压力|stress
疲れる|つかれる|累|get tired
休む|やすむ|休息；请假|rest; take time off
治る|なおる|（病）好|heal, recover
注射|ちゅうしゃ|打针|injection
アレルギー|アレルギー|过敏|allergy
"""),
("work","打工·工作","Work & part-time jobs","briefcase","N3","""
仕事|しごと|工作|work, job
アルバイト|アルバイト|打工|part-time job
会社|かいしゃ|公司|company
会社員|かいしゃいん|公司职员|office worker
社長|しゃちょう|社长|company president
上司|じょうし|上司|boss
同僚|どうりょう|同事|colleague
部下|ぶか|下属|subordinate
給料|きゅうりょう|工资|salary
時給|じきゅう|时薪|hourly wage
面接|めんせつ|面试|interview
履歴書|りれきしょ|履历书|résumé
応募|おうぼ|应聘；报名|application
採用|さいよう|录用|hiring
シフト|シフト|排班|shift
残業|ざんぎょう|加班|overtime
休暇|きゅうか|休假|leave, holiday
会議|かいぎ|会议|meeting
書類|しょるい|文件|documents
締め切り|しめきり|截止日期|deadline
出張|しゅっちょう|出差|business trip
通勤|つうきん|通勤|commuting
就職|しゅうしょく|就职|getting a job
働く|はたらく|工作|work
辞める|やめる|辞职|quit
経験|けいけん|经验|experience
責任|せきにん|责任|responsibility
接客|せっきゃく|接待客人|customer service
いらっしゃいませ|いらっしゃいませ|欢迎光临|welcome (to a shop)
お疲れ様です|おつかれさまです|辛苦了|thanks for your hard work
資格外活動許可|しかくがいかつどうきょか|资格外活动许可|work permit for students
"""),
("office","办手续·银行·邮局","Offices, banks & post","building.columns","N3","""
市役所|しやくしょ|市政府|city hall
区役所|くやくしょ|区政府|ward office
在留カード|ざいりゅうカード|在留卡|residence card
ビザ|ビザ|签证|visa
パスポート|パスポート|护照|passport
手続き|てつづき|手续|procedure
申請|しんせい|申请|application (official)
届け|とどけ|申报|notification (form)
書類|しょるい|文件|documents
記入|きにゅう|填写|filling in
印鑑|いんかん|印章|personal seal
サイン|サイン|签名|signature
窓口|まどぐち|窗口|counter
番号札|ばんごうふだ|号码牌|number ticket
銀行|ぎんこう|银行|bank
口座|こうざ|账户|bank account
暗証番号|あんしょうばんごう|密码|PIN
振り込み|ふりこみ|转账汇款|bank transfer
引き出す|ひきだす|取（钱）|withdraw
預ける|あずける|存；寄存|deposit
ATM|エーティーエム|自动取款机|ATM
郵便局|ゆうびんきょく|邮局|post office
手紙|てがみ|信|letter
はがき|はがき|明信片|postcard
切手|きって|邮票|stamp
荷物|にもつ|行李；包裹|luggage; parcel
送る|おくる|寄；送|send
届く|とどく|送到|arrive (delivered)
宅配便|たくはいびん|快递|home delivery
不在票|ふざいひょう|未投递通知单|missed-delivery slip
国民健康保険|こくみんけんこうほけん|国民健康保险|national health insurance
携帯電話|けいたいでんわ|手机|mobile phone
契約|けいやく|合同；签约|contract
"""),
("weather","天气·自然","Weather & nature","cloud.sun","N4","""
天気|てんき|天气|weather
天気予報|てんきよほう|天气预报|weather forecast
晴れ|はれ|晴|sunny
曇り|くもり|阴|cloudy
雨|あめ|雨|rain
雪|ゆき|雪|snow
風|かぜ|风|wind
台風|たいふう|台风|typhoon
雷|かみなり|雷|thunder
地震|じしん|地震|earthquake
梅雨|つゆ|梅雨|rainy season
気温|きおん|气温|temperature
湿度|しつど|湿度|humidity
暑い|あつい|热|hot (weather)
寒い|さむい|冷|cold (weather)
暖かい|あたたかい|暖和|warm
涼しい|すずしい|凉快|cool
蒸し暑い|むしあつい|闷热|humid
季節|きせつ|季节|season
春|はる|春天|spring
夏|なつ|夏天|summer
秋|あき|秋天|autumn
冬|ふゆ|冬天|winter
傘|かさ|伞|umbrella
傘をさす|かさをさす|打伞|put up an umbrella
空|そら|天空|sky
太陽|たいよう|太阳|sun
月|つき|月亮|moon
星|ほし|星星|star
山|やま|山|mountain
川|かわ|河|river
海|うみ|海|sea
森|もり|森林|forest
花|はな|花|flower
桜|さくら|樱花|cherry blossom
紅葉|こうよう|红叶|autumn leaves
降る|ふる|（雨雪）下|fall (rain, snow)
止む|やむ|（雨）停|stop (rain)
吹く|ふく|刮（风）|blow
避難|ひなん|避难|evacuation
"""),
("travel","旅行·观光","Travel & sightseeing","suitcase","N4","""
旅行|りょこう|旅行|travel
観光|かんこう|观光|sightseeing
観光地|かんこうち|景点|tourist spot
ホテル|ホテル|酒店|hotel
旅館|りょかん|日式旅馆|Japanese inn
温泉|おんせん|温泉|hot spring
チェックイン|チェックイン|入住|check-in
チェックアウト|チェックアウト|退房|check-out
お土産|おみやげ|特产；伴手礼|souvenir
写真を撮る|しゃしんをとる|拍照|take a photo
お寺|おてら|寺庙|temple
神社|じんじゃ|神社|shrine
お城|おしろ|城堡|castle
博物館|はくぶつかん|博物馆|museum
美術館|びじゅつかん|美术馆|art museum
入場料|にゅうじょうりょう|门票费|admission fee
案内|あんない|向导；介绍|guide, information
地図|ちず|地图|map
パンフレット|パンフレット|小册子|brochure
景色|けしき|景色|scenery
有名|ゆうめい|有名|famous
楽しい|たのしい|愉快|fun
泊まる|とまる|住宿|stay overnight
出発|しゅっぱつ|出发|departure
到着|とうちゃく|到达|arrival
荷物|にもつ|行李|luggage
迷う|まよう|迷路；犹豫|get lost
海外|かいがい|海外|overseas
帰国|きこく|回国|returning home (to one's country)
"""),
("people","家人·人际","Family & relationships","person.2","N4","""
家族|かぞく|家人|family
両親|りょうしん|父母|parents
父|ちち|（我）父亲|(my) father
母|はは|（我）母亲|(my) mother
お父さん|おとうさん|父亲（尊称）|father
お母さん|おかあさん|母亲（尊称）|mother
兄|あに|（我）哥哥|(my) older brother
姉|あね|（我）姐姐|(my) older sister
弟|おとうと|弟弟|younger brother
妹|いもうと|妹妹|younger sister
兄弟|きょうだい|兄弟姐妹|siblings
祖父|そふ|祖父|grandfather
祖母|そぼ|祖母|grandmother
夫|おっと|丈夫|husband
妻|つま|妻子|wife
子供|こども|孩子|child
赤ちゃん|あかちゃん|婴儿|baby
友達|ともだち|朋友|friend
恋人|こいびと|恋人|boyfriend/girlfriend
親友|しんゆう|好朋友|best friend
知り合い|しりあい|熟人|acquaintance
結婚|けっこん|结婚|marriage
紹介|しょうかい|介绍|introduction
約束|やくそく|约定|promise, appointment
連絡|れんらく|联系|contact
相談|そうだん|商量|consultation
お礼|おれい|谢礼；道谢|thanks
お祝い|おいわい|祝贺|celebration
誕生日|たんじょうび|生日|birthday
付き合う|つきあう|交往|go out with; keep company
会う|あう|见面|meet
助ける|たすける|帮助|help
世話|せわ|照顾|care
"""),
("feelings","感情·性格","Feelings & personality","face.smiling","N3","""
嬉しい|うれしい|高兴|happy
悲しい|かなしい|悲伤|sad
寂しい|さびしい|寂寞|lonely
楽しい|たのしい|愉快|fun, enjoyable
怖い|こわい|可怕|scary
恥ずかしい|はずかしい|害羞；丢脸|embarrassed
心配|しんぱい|担心|worry
安心|あんしん|放心|relief
緊張|きんちょう|紧张|nervousness
驚く|おどろく|吃惊|be surprised
怒る|おこる|生气|get angry
泣く|なく|哭|cry
笑う|わらう|笑|laugh
困る|こまる|为难|be in trouble
疲れる|つかれる|累|get tired
退屈|たいくつ|无聊|boredom
感動|かんどう|感动|being moved
後悔|こうかい|后悔|regret
自信|じしん|自信|confidence
気持ち|きもち|心情|feeling
優しい|やさしい|温柔|kind
厳しい|きびしい|严格|strict
真面目|まじめ|认真|serious, diligent
明るい|あかるい|开朗；明亮|cheerful; bright
大人しい|おとなしい|老实；文静|quiet, gentle
親切|しんせつ|亲切|kind, helpful
わがまま|わがまま|任性|selfish
素直|すなお|坦率；听话|honest, obedient
積極的|せっきょくてき|积极的|proactive
消極的|しょうきょくてき|消极的|passive
性格|せいかく|性格|personality
努力|どりょく|努力|effort
我慢|がまん|忍耐|endurance
"""),
("time","时间·日期","Time & dates","calendar","N5","""
今日|きょう|今天|today
明日|あした|明天|tomorrow
昨日|きのう|昨天|yesterday
毎日|まいにち|每天|every day
今週|こんしゅう|这周|this week
来週|らいしゅう|下周|next week
先週|せんしゅう|上周|last week
今月|こんげつ|这个月|this month
来月|らいげつ|下个月|next month
先月|せんげつ|上个月|last month
今年|ことし|今年|this year
来年|らいねん|明年|next year
去年|きょねん|去年|last year
朝|あさ|早上|morning
昼|ひる|中午|noon
夕方|ゆうがた|傍晚|evening
夜|よる|夜晚|night
午前|ごぜん|上午|a.m.
午後|ごご|下午|p.m.
時間|じかん|时间|time
〜時|じ|……点|o'clock
〜分|ふん|……分|minute(s)
半|はん|半|half
週末|しゅうまつ|周末|weekend
平日|へいじつ|工作日|weekday
休み|やすみ|休息日；假期|holiday, break
夏休み|なつやすみ|暑假|summer holidays
祝日|しゅくじつ|节假日|public holiday
最近|さいきん|最近|recently
将来|しょうらい|将来|future
今度|こんど|这次；下次|this time; next time
すぐ|すぐ|马上|immediately
いつも|いつも|总是|always
ときどき|ときどき|有时|sometimes
"""),
("hobby","兴趣·运动","Hobbies & sports","figure.run","N4","""
趣味|しゅみ|爱好|hobby
音楽|おんがく|音乐|music
映画|えいが|电影|movie
読書|どくしょ|读书|reading
料理|りょうり|做菜|cooking
旅行|りょこう|旅行|travel
写真|しゃしん|照片|photo
絵|え|画|picture
歌|うた|歌|song
歌う|うたう|唱|sing
踊る|おどる|跳舞|dance
弾く|ひく|弹（乐器）|play (instrument)
楽器|がっき|乐器|musical instrument
ゲーム|ゲーム|游戏|game
漫画|まんが|漫画|manga
アニメ|アニメ|动画|anime
スポーツ|スポーツ|运动|sport
サッカー|サッカー|足球|soccer
野球|やきゅう|棒球|baseball
水泳|すいえい|游泳|swimming
泳ぐ|およぐ|游泳|swim
走る|はしる|跑|run
散歩|さんぽ|散步|walk
試合|しあい|比赛|match
練習|れんしゅう|练习|practice
勝つ|かつ|赢|win
負ける|まける|输|lose
集める|あつめる|收集|collect
興味|きょうみ|兴趣|interest
"""),
("tech","手机·网络","Phone & internet","iphone","N3","""
スマホ|スマホ|智能手机|smartphone
パソコン|パソコン|电脑|computer
インターネット|インターネット|互联网|internet
メール|メール|邮件|email
アプリ|アプリ|应用|app
パスワード|パスワード|密码|password
ログイン|ログイン|登录|log in
ダウンロード|ダウンロード|下载|download
検索|けんさく|搜索|search
画面|がめん|画面；屏幕|screen
充電|じゅうでん|充电|charging
電源|でんげん|电源|power
保存|ほぞん|保存|save
送信|そうしん|发送|send (data)
返信|へんしん|回复|reply
既読|きどく|已读|read (message)
電話|でんわ|电话|telephone
電話番号|でんわばんごう|电话号码|phone number
番号|ばんごう|号码|number
動画|どうが|视频|video
情報|じょうほう|信息|information
設定|せってい|设置|settings
故障|こしょう|故障|breakdown
"""),
("exam","留学·考试","Study abroad & exams","pencil.and.list.clipboard","N3","""
留学|りゅうがく|留学|study abroad
受験|じゅけん|应试；报考|taking an entrance exam
受験生|じゅけんせい|考生|exam candidate
入学試験|にゅうがくしけん|入学考试|entrance exam
出願|しゅつがん|报名（志愿）|application
願書|がんしょ|报名表|application form
志望校|しぼうこう|志愿学校|school of choice
志望理由|しぼうりゆう|报考理由|reason for applying
合格|ごうかく|合格；考上|pass
不合格|ふごうかく|不合格|fail
受験票|じゅけんひょう|准考证|admission ticket
会場|かいじょう|会场|venue
解答|かいとう|解答|answer
解答用紙|かいとうようし|答题纸|answer sheet
問題|もんだい|问题；题|question, problem
選択肢|せんたくし|选项|choices
正解|せいかい|正确答案|correct answer
点数|てんすう|分数|score
得点|とくてん|得分|points scored
満点|まんてん|满分|full marks
平均|へいきん|平均|average
読解|どっかい|阅读理解|reading comprehension
聴解|ちょうかい|听力理解|listening comprehension
記述|きじゅつ|记述；写作|written description
小論文|しょうろんぶん|小论文|short essay
作文|さくぶん|作文|composition
原稿用紙|げんこうようし|稿纸|manuscript paper
面接|めんせつ|面试|interview
推薦|すいせん|推荐|recommendation
成績証明書|せいせきしょうめいしょ|成绩证明|transcript
卒業証明書|そつぎょうしょうめいしょ|毕业证明|certificate of graduation
日本留学試験|にほんりゅうがくしけん|日本留学考试（EJU）|EJU
日本語能力試験|にほんごのうりょくしけん|日语能力考试（JLPT）|JLPT
文系|ぶんけい|文科|humanities track
理系|りけい|理科|science track
総合科目|そうごうかもく|综合科目|Japan and the World
数学|すうがく|数学|mathematics
物理|ぶつり|物理|physics
化学|かがく|化学|chemistry
生物|せいぶつ|生物|biology
時間配分|じかんはいぶん|时间分配|time allocation
見直す|みなおす|检查；重新看|look over again
"""),
("academic","学术·小论文","Academic & essay words","text.book.closed","N2","""
社会|しゃかい|社会|society
環境|かんきょう|环境|environment
経済|けいざい|经济|economy
政治|せいじ|政治|politics
文化|ぶんか|文化|culture
教育|きょういく|教育|education
技術|ぎじゅつ|技术|technology
科学|かがく|科学|science
国際化|こくさいか|国际化|internationalization
少子高齢化|しょうしこうれいか|少子老龄化|declining birthrate and aging
人口|じんこう|人口|population
資源|しげん|资源|resources
地球温暖化|ちきゅうおんだんか|全球变暖|global warming
情報化|じょうほうか|信息化|informatization
価値観|かちかん|价值观|values
問題点|もんだいてん|问题所在|issue
原因|げんいん|原因|cause
結果|けっか|结果|result
影響|えいきょう|影响|influence
解決|かいけつ|解决|solution
対策|たいさく|对策|countermeasure
課題|かだい|课题|challenge
意見|いけん|意见|opinion
主張|しゅちょう|主张|claim
根拠|こんきょ|根据|grounds
理由|りゆう|理由|reason
例|れい|例子|example
具体的|ぐたいてき|具体的|concrete
一般的|いっぱんてき|一般的|general
比較|ひかく|比较|comparison
分析|ぶんせき|分析|analysis
調査|ちょうさ|调查|survey
増加|ぞうか|增加|increase
減少|げんしょう|减少|decrease
変化|へんか|变化|change
発展|はってん|发展|development
重要|じゅうよう|重要|important
必要|ひつよう|必要|necessary
可能性|かのうせい|可能性|possibility
利点|りてん|优点|advantage
欠点|けってん|缺点|disadvantage
賛成|さんせい|赞成|agreement
反対|はんたい|反对|opposition
確かに|たしかに|的确|certainly
しかし|しかし|但是|however
したがって|したがって|因此|therefore
一方|いっぽう|另一方面|on the other hand
例えば|たとえば|例如|for example
つまり|つまり|也就是说|in other words
まず|まず|首先|first
次に|つぎに|其次|next
最後に|さいごに|最后|finally
以上のことから|いじょうのことから|综上所述|from the above
考えられる|かんがえられる|可以认为|it can be thought that
述べる|のべる|陈述|state
"""),
("interview","面试用语","Interview expressions","person.wave.2","N3","""
失礼します|しつれいします|打扰了（进门）|excuse me (entering)
よろしくお願いいたします|よろしくおねがいいたします|请多关照|thank you in advance (formal)
申します|もうします|叫（谦让）|I am called (humble)
御校|おんこう|贵校（口语）|your school (spoken)
貴校|きこう|贵校（书面）|your school (written)
志望動機|しぼうどうき|报考动机|motivation for applying
長所|ちょうしょ|长处|strength
短所|たんしょ|短处|weakness
将来の夢|しょうらいのゆめ|将来的梦想|future dream
学びたい|まなびたい|想学习|want to learn
研究|けんきゅう|研究|research
関心|かんしん|关心；兴趣|interest
貢献|こうけん|贡献|contribution
目標|もくひょう|目标|goal
きっかけ|きっかけ|契机|trigger, start
経験|けいけん|经验|experience
挑戦|ちょうせん|挑战|challenge
身につける|みにつける|掌握|acquire (a skill)
活かす|いかす|活用|make use of
努める|つとめる|努力|strive
ありがとうございました|ありがとうございました|谢谢（结束）|thank you very much
"""),
]

def parse():
    out=[]
    for sid,zh,en,icon,lvl,body in SCENES:
        words=[]
        for line in body.strip().splitlines():
            p=line.strip().split("|")
            assert len(p)==4,(sid,line)
            words.append(tuple(p))
        out.append((sid,zh,en,icon,lvl,words))
    return out
