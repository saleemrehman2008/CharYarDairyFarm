/// The app's English, written the way the farm speaks it.
///
/// Roman Urdu, not Urdu script: the same alphabet, the same numerals, the same
/// left-to-right page. Spellings follow how people actually type on WhatsApp
/// in Pakistan (khaata, hisaab, wasooli), not a transliteration scheme.
///
/// Banking and dairy words that arrived in Pakistan in English are left in
/// English on purpose — "bill", "cash", "order", "litre", "bank" — because
/// that is what a rider and a customer say out loud. Translating them would
/// make the app harder to read, not easier.
///
/// Keys are the exact English the screen passes to `L.t`. A phrase not listed
/// here shows in English.
const Map<String, String> romanUrdu = {
  // ---- Roles and people ----
  'Master': 'Master',
  'Co-founder': 'Co-founder',
  'Delivery staff': 'Rider',
  'Customer': 'Customer',
  'Co-founders': 'Saathi',
  'Partners': 'Saathi',
  'Team': 'Team',
  'Sign out': 'Sign out',
  'Sign in with Google': 'Google se sign in karen',

  // ---- Navigation ----
  'Home': 'Home',
  'Orders': 'Orders',
  'Accounts': 'Hisaab',
  'Cattle': 'Maweshi',
  'More': 'Aur',
  'Round': 'Round',
  'My day': 'Mera din',
  'Collect': 'Wasooli',
  'Shop': 'Shop',
  'Cart': 'Cart',
  'Khaata': 'Khaata',
  'Approvals': 'Manzoori',
  'Reports': 'Report',
  'Report': 'Report',
  'Settings': 'Settings',
  'Activity log': 'Kaam ka record',
  'Handovers': 'Handover',
  'Payment details': 'Payment ki tafseel',
  'Products': 'Cheezen',
  'Bills': 'Bill',
  'New entry': 'Nayi entry',

  // ---- Money ----
  'Cash in hand': 'Farm ke paas cash',
  'With the rider': 'Rider ke paas',
  'To receive': 'Lena hai',
  'To pay': 'Dena hai',
  'Sales': 'Farokht',
  'Costs': 'Kharcha',
  'Running costs': 'Chalne ka kharcha',
  'Expenses': 'Kharche',
  'Purchases': 'Khareed',
  'Receipts': 'Wasooli',
  'Payments': 'Adaigi',
  'Profit': 'Munafa',
  'Net': 'Net',
  'Total': 'Kul',
  'Balance': 'Baqaya',
  'Paid': 'Ada ho gaya',
  'Unpaid': 'Baqaya',
  'Amount': 'Raqam',
  'Rate': 'Rate',
  'Accounts receivable': 'Lena hai',
  'Accounts payable': 'Dena hai',
  'Capital': 'Sarmaya',
  'Investment': 'Investment',
  'Withdraw': 'Nikalna hai',
  'Add to investment': 'Investment me daalen',
  'Received': 'Mil gaya',
  'All': 'Sab',
  'Receivable': 'Lena hai',
  'Payable': 'Dena hai',

  // ---- Doing things ----
  'Save': 'Save karen',
  'Cancel': 'Rehne den',
  'Delete': 'Mitayen',
  'Undo': 'Wapas karen',
  'Approve': 'Manzoor karen',
  'Approved': 'Manzoor',
  'Reject': 'Mana karen',
  'Confirm': 'Pakka karen',
  'Close': 'Band karen',
  'Add': 'Shamil karen',
  'Edit': 'Badlen',
  'Done': 'Ho gaya',
  'Pending': 'Baqi hai',
  'Completed': 'Mukammal',
  'Open': 'Khula',
  'Refresh': 'Nayi khabar len',
  'Try again': 'Dobara koshish karen',
  'Not now': 'Abhi nahi',
  'Search': 'Dhoonden',
  'Mark paid': 'Ada shuda likhen',
  'Mark delivered': 'Delivered likhen',
  'Delivered': 'Pohanch gaya',
  'Morning': 'Subah',
  'Evening': 'Sham',
  'Today': 'Aaj',
  'Yesterday': 'Kal',

  // ---- Milk and the round ----
  'Milk': 'Doodh',
  'Litres': 'Litre',
  'Ghee': 'Ghee',
  'Deliveries': 'Delivery',
  'Spot sale': 'Spot sale',
  'Handover': 'Handover',
  'Loaded': 'Le kar gaya',
  'Returned': 'Wapas laya',
  'Cash collected': 'Cash wasool',
  'Left to deliver': 'Baqi delivery',
  'Which milking?': 'Kaun sa waqt?',
  'Bought in from another farm': 'Doosre farm se khareeda',
  'Our own herd': 'Humara apna doodh',
  'Milk sold': 'Doodh ki sale',
  'Paid for milk bought in': 'Khareede hue doodh ki adaigi',
  'Left on the milk': 'Doodh per bacha',
  'at Rs %s a litre on average': 'ausatan Rs %s fi litre',
  'more was bought in than went out — check the entries':
      'gaya us se ziyada khareeda gaya — entries dekh lein',
  'What the milk itself left, before feed, salaries and everything else the '
          'farm spends.':
      'Sirf doodh per kitna bacha — wanda, tankhwah aur baqi kharchon se '
      'pehle.',
  '%s L was entered before the app asked which milking. Those litres are in '
          'the totals above but in neither half.':
      '%s L us waqt likha gaya jab app waqt nahi poochti thi. Wo litre upar '
      'ke total mein hain, magar subah ya sham kisi mein nahi.',

  // ---- The period ----
  'Month': 'Month',
  'Period': 'Period',
  'Close month': 'Month band karen',
  'Send to founders': 'Founders ko bhejen',
  'Your share': 'Aap ka hissa',
  'Profit to share': 'Munafa baantne ko',
  'Sealed': 'Jam chuka',
  'Waiting': 'Intezaar',

  // ---- Cattle ----
  'Buffalo': 'Bhains',
  'Cow': 'Gaay',
  'Calf': 'Bacha',
  'Goat': 'Bakri',
  'Tag': 'Tag',
  'Vaccination': 'Teeka',
  'Health': 'Sehat',
  'Photo': 'Tasveer',
  'Add photo': 'Tasveer lagayen',

  // ---- Words the app says back ----
  'Nothing here yet.': 'Abhi yahan kuch nahi.',
  'Nothing to show.': 'Dikhane ko kuch nahi.',
  'Needs attention': 'Tawajjo chahiye',
  'This cannot be undone.': 'Ye wapas nahi hoga.',
  'Language': 'Zubaan',
  'My account': 'Mera account',
  'Theme': 'Rang',
  'Dark': 'Kaala',
  'Glow': 'Sabz',
  'Ember': 'Narangi',
  'Light': 'Safed',
  'Dark is easiest at four in the morning and after sunset. Light is easiest '
          'in the sun. It is yours alone; nobody else on the farm changes '
          'with it.':
      'Subah chaar baje aur sham ke baad kaala aasaan rehta hai, dhoop mein '
      'safed. Ye sirf aap ka hai; farm mein kisi aur ka nahi badalta.',
  // ---- The farm's room ----
  'Chat': 'Baat',
  'Farm room': 'Farm ka kamra',
  'Say something to the others': 'Baqi sab se kuch kahen',
  'Nothing said here yet.': 'Abhi yahan kuch nahi kaha gaya.',
  'This room is only for the people who run the farm. Write a name with an @ '
          'in front of it to call somebody out.':
      'Ye kamra sirf un logon ke liye hai jo farm chalate hain. Kisi ko '
      'pukaarna ho to naam se pehle @ lagayen.',
  // ---- Home and getting around ----
  'Farm dashboard': 'Farm ka dashboard',
  'Do': 'Kaam',
  'Every day': 'Rozana',
  'The farm': 'Farm',
  'The farm itself': 'Khud farm',
  'Master only': 'Sirf master',
  'You': 'Aap',
  'Signed in as': 'Sign in kiye hue',
  'Users': 'Log',
  'Users & roles': 'Log aur un ka kaam',
  'User': 'Naya banda',
  'Team access': 'Team ki ijazat',
  'Google Sheets': 'Google Sheets',
  'Export books': 'Hisaab bahar nikalen',
  'Preparing files…': 'Files tayyar ho rahi hain…',
  'Nothing to export yet.': 'Abhi nikalne ko kuch nahi.',
  '%s files ready — pick where to save them':
      '%s files tayyar — batayen kahan save karni hain',
  'Could not export. %s': 'Nahi nikal saka. %s',
  'No sheet linked yet.': 'Abhi koi sheet jori nahi gayi.',
  'Could not open the sheet.': 'Sheet nahi khul saki.',
  'Products & rates': 'Cheezen aur rate',
  'Rates': 'Rate',
  'Cattle register': 'Maweshi register',
  'Khaata bills': 'Khaata ke bill',
  'Khaata sign-ups': 'Naye khaate',
  'Daily round': 'Rozana round',
  'Money to collect': 'Wasooli',
  'Orders to deliver': 'Pohanchane wale orders',
  'My orders': 'Mere orders',
  'Checkout': 'Checkout',
  'Loading…': 'Khul raha hai…',

  // ---- Money on the home page ----
  'Everything the farm can spend today.': 'Jo farm aaj kharch kar sakta hai.',
  '%s is still with the rider': '%s abhi rider ke paas hai',
  'feed, salaries, bills': 'wanda, tankhwah, bill',
  '+ %s assets': '+ %s ki cheezen khareedi',
  '%s unpaid': '%s baqaya',
  '%s bills': '%s bill',
  '%s entries': '%s entries',
  'Advance still owed': 'Advance abhi baqi hai',
  'Not coming back': 'Wapas nahi aana',
  'Take it back': 'Wapas le lein',
  'The app reads in Urdu too': 'App Urdu me bhi parhi ja sakti hai',
  'It opens in English for everybody. You can read it in Roman Urdu — Urdu in English letters — or in Urdu script. Change it on your own account; it changes nothing for anybody else.':
      'App sab ke liye English me khulti hai. Aap ise Roman Urdu me parh sakte hain — Urdu, English harfon me — ya Urdu ki apni likhai me. Apne account se badal lein; kisi aur ke liye kuch nahi badlega.',
  'Change it': 'Badal lein',
  'Keep English': 'English hi rakhein',
  'Take this record off?': 'Ye record hata dein?',
  '%s comes off the wage list for good. Only a record nothing has been paid against can go — if a wage has been paid to him the app will say so and leave him alone.':
      '%s hamesha ke liye wage list se hat jayega. Sirf wo record hat sakta hai jis per kuch nahi diya gaya — agar us ko tankhwah mili hai to app bata degi aur us ko chhor degi.',
  '%s removed': '%s hata diya',
  'Open his lines': 'Us ki lines kholein',
  'This is not the farm\'s cash in his pocket. It is %s of his own money put onto his investment with no entry behind it — so a handover cannot put it right.':
      'Ye farm ka naqd us ki jaib me nahi hai. Ye %s us ka apna paisa hai jo us ke investment per dala gaya aur us ke peeche koi entry nahi — is liye transfer se theek nahi hoga.',
  'Was this his own money?': 'Kya ye us ki apni jaib se tha?',
  'Put it onto what %s has invested, against this entry.':
      'Is entry ke saath %s ke investment me daal dein.',
  '%s has it on his investment for this entry.':
      'Is entry per %s ke investment me hai.',
  'On %s\'s investment': '%s ke investment me',
  'Off %s\'s investment': '%s ke investment se bahar',
  'Split it between them': 'Aapas me baant dein',
  'Whose own money paid for it': 'Kis ki apni jaib se gaya',
  'Change whose money': 'Kis ka paisa tha, badlein',
  'Move his money too?': 'Us ka paisa bhi le jayen?',
  'Move it': 'Le jayen',
  'Moved %s': '%s le gaye',
  'His money cannot move': 'Us ka paisa nahi hil sakta',
  'I see': 'Samajh gaya',
  'Nobody\'s — the farm\'s own cash paid for this. Nothing is on anybody\'s investment for it.':
      'Kisi ki nahi — farm ke apne paison se hua. Kisi ke investment per kuch nahi.',
  'This is the one that moves what a man has put into the farm. Changing the name above does not.':
      'Investment yehi hilata hai. Upar wala naam badalne se kuch nahi hilta.',
  '%s is on their investment for this entry. Changing the name above does not move it — this does.':
      'Is entry per %s un ke investment me hai. Upar wala naam badalne se wo nahi hilta — yeh hilata hai.',
  'Whose hands the farm\'s money passed through. This alone does not say it was his own money — that is the question below.':
      'Farm ka paisa kis ke haath se guzra. Is se ye nahi hota ke paisa us ka apna tha — wo neeche wala sawal hai.',
  'Take it back?': 'Wapas le lein?',
  'Taken back': 'Wapas le liya',
  '%s payment': '%s payment',
  '%s payments': '%s payment',
  'Where the money is': 'Paisa kahan kahan hai',
  'Co-founders put in': 'Saathiyon ne daala',
  'Cattle & equipment bought': 'Maweshi aur saman khareeda',
  'the farm still owns these': 'ye ab bhi farm ki milkiyat hain',
  'Running costs so far': 'Ab tak ka kharcha',
  'Sales so far': 'Ab tak ki farokht',
  'Still to collect': 'Abhi lena hai',
  'Still to pay': 'Abhi dena hai',
  'taken at doors, not handed in yet':
      'darwazon se mila, abhi jama nahi karaya',
  'Earned, not held': 'Kamaya, haath me nahi',
  'costs': 'kharcha',
  'a month': 'ek maheene ka',
  'Order': 'Order',
  '%s wants a monthly account': '%s maheewar khaata chahta hai',
  '%s signed up': '%s ne account banaya',
  'Nothing waiting. The farm is up to date.':
      'Kuch baqi nahi. Farm poora update hai.',
  '%s of cattle & equipment bought is not counted here — the farm still owns it.':
      '%s ke maweshi aur saman yahan shumar nahi — wo ab bhi farm ke hain.',
  'This period has spent more than it has sold. That is not money lost — the farm still holds %s in cash. It is normal while stocking up: feed is bought in one go and eaten over months, while milk sells a little each day.':
      'Is period me farokht se zyada kharch hua hai. Paisa doob nahi gaya — farm ke paas ab bhi %s cash hai. Stock jama karte waqt yehi hota hai: wanda ek saath aata hai aur maheenon chalta hai, jab ke doodh roz thora thora bikta hai.',
  'Add co-founders before closing a period — there is nobody to share the profit with yet.':
      'Period band karne se pehle saathi shamil karen — abhi munafa baantne ko koi hai hi nahi.',
  'Work out shares': 'Hissay nikalen',
  '%s is out for decisions': '%s faisle ke liye bheja hua hai',

  // ---- The ledger ----
  'Add an entry': 'Nayi entry lagayen',
  'Nothing booked here yet. Tap Add to start.':
      'Abhi yahan kuch nahi likha. Shuru karne ke liye Add dabayen.',
  'All farm money in one place: milk & product sales, cattle, feed, bills, rent, food, salaries. Anything sold or bought on credit stays unpaid until you mark it paid.':
      'Farm ka saara paisa ek jagah: doodh aur cheezon ki farokht, maweshi, wanda, bill, kiraya, khana, tankhwah. Jo udhaar bika ya khareeda gaya wo baqaya rahega jab tak aap ada shuda na likhen.',
  'Delete entry': 'Entry mitayen',
  'farm asset · not a cost': 'farm ka maal · kharcha nahi',
  'not received': 'mila nahi',
  'not paid': 'diya nahi',
  'Sales this period': 'Is period ki farokht',

  // ---- The report ----
  'Chart': 'Chart',
  'Detail': 'Tafseel',
  'Money in': 'Aamdani',
  'Money out': 'Kharcha',
  '%s in, %s out': '%s aaya, %s gaya',
  'This period': 'Ye period',
  'Last 3 months': 'Pichle 3 maheene',
  'This year': 'Is saal',
  'Everything': 'Sab kuch',
  'Nothing booked in this stretch yet.': 'Is arse me abhi kuch nahi likha.',
  'Nothing here.': 'Yahan kuch nahi.',
  'Less cattle & equipment': 'Maweshi aur saman nikal kar',
  'Cattle and equipment are taken off the costs, because the money bought something the farm still has.':
      'Maweshi aur saman kharche se nikal diye jate hain, kyunke us paise se koi cheez aayi jo ab bhi farm ke paas hai.',
  '%s of cattle and equipment was bought in this stretch. It is not counted as a cost above — the farm owns it.':
      'Is arse me %s ke maweshi aur saman khareede gaye. Upar kharche me shumar nahi — wo farm ki milkiyat hain.',

  // ---- A co-founder's own page ----
  'Your share · %s': 'Aap ka hissa · %s',
  'of %s made in %s so far': '%s me se, jo %s me ab tak kamaya',
  'Your capital': 'Aap ka sarmaya',
  'put in from your pocket': 'apni jeb se daala',
  'incl. %s left in': 'is me %s chhora hua',
  'Farm balance': 'Farm ka balance',
  'cash in hand': 'haath me cash',
  '%s with the rider': '%s rider ke paas',
  'Margin': 'Munafe ki shirakat',
  'of %s sold': '%s ki farokht me se',
  'Milk out': 'Doodh gaya',
  'A DAY': 'ROZANA',
  'THIS PERIOD': 'IS PERIOD ME',
  'Across %s days of selling. Counted from the milk that was sold.':
      '%s din ki farokht per. Jo doodh bika usi se ginaa gaya hai.',
  'Look at': 'Dekhen',
  'Awaiting approval': 'Manzoori ka intezaar',
  'Nothing needs your approval right now.':
      'Abhi aap ki manzoori kisi cheez ko nahi chahiye.',
  'Open the Approvals tab to act on these.':
      'Manzoori wala tab kholen aur faisla karen.',
  'Your profit history': 'Aap ke munafe ka record',
  'No capital recorded for you yet.': 'Abhi aap ka koi sarmaya likha nahi.',
  'No period has been closed yet.': 'Abhi koi period band nahi hua.',
  'Taken out': 'Nikala',
  'Left in as investment': 'Investment ke tor per chhora',
  'Entered by %s': 'Entry %s ne ki',

  // ---- Google Sheet ----
  'Google Sheet': 'Google Sheet',
  'A second copy of the books, kept up to date by itself. Every change in the '
          'app reaches the Sheet a few seconds later — there is nothing to '
          'press.':
      'Hisaab ki doosri naqal, jo khud ba khud update rehti hai. App me jo bhi '
      'badle wo chand second me Sheet tak pohanch jata hai — kuch dabana '
      'nahi parta.',
  'not linked': 'juri nahi',
  'needs permission': 'ijazat chahiye',
  'live': 'live',
  'Paste the sheet link': 'Sheet ka link yahan lagayen',
  'Link this sheet': 'Ye sheet joren',
  'Sheet linked.': 'Sheet jur gayi.',
  'That does not look like a Google Sheet link.':
      'Ye Google Sheet ka link nahi lag raha.',
  'Allow the app to write to it': 'App ko likhne ki ijazat den',
  'Allowed. The Sheet will keep up on its own now.':
      'Ijazat mil gayi. Ab Sheet khud saath chalti rahegi.',
  'Google did not allow it. %s': 'Google ne ijazat nahi di. %s',
  'Nothing written to it yet.': 'Abhi is me kuch nahi likha gaya.',
  'Last written %s': 'Aakhri bar likha %s',
  'Write it now': 'Abhi likh den',
  'Written to the Sheet.': 'Sheet me likh diya.',
  'Could not write. %s': 'Likh nahi saka. %s',
  'Use another sheet': 'Koi aur sheet',
  'The Sheet needs to be shared so that anyone with the link can edit it. The '
          'app writes its own tabs — Summary, Entries, Periods, Co-founders, '
          'Khaata, Deliveries, Cattle — and rewrites them each time. Any other '
          'tab you build is left alone.':
      'Sheet aisi share honi chahiye ke jis ke paas link ho wo edit kar sake. '
      'App apne tabs likhti hai — Summary, Entries, Periods, Co-founders, '
      'Khaata, Deliveries, Cattle — aur har bar naye sire se. Jo tab aap '
      'khud banayen us ko haath nahi lagati.',

  // ---- The running ledger ----
  'closed here': 'yahan band hua',
  'Started %s': 'Shuru hua %s',
  'open now': 'abhi khula hai',
  'sealed — waiting on the co-founders': 'jam gaya — saathiyon ka intezaar',
  'earlier': 'is se pehle',
  '%s shared between the co-founders': '%s saathiyon me banta',
  'Nothing was shared out of this one.': 'Is me se kuch nahi banta.',

  // ---- Zero se ab tak ----
  'Summary': 'Khulasa',
  'Made since day one': 'Shuru se ab tak kamaya',
  'All time': 'Shuru se',
  '%s sold, %s spent on running the farm':
      '%s ka bika, %s farm chalane per kharch hua',
  'Put in': 'Daala gaya',
  'by the co-founders': 'saathiyon ne',
  'Sold': 'Bika',
  'Spent': 'Kharch',
  'Owns': 'Milkiyat',
  'cattle & equipment': 'maweshi aur saman',
  'Cash now': 'Abhi cash',
  'Period by period': 'Har period ka hisaab',
  'Newest first. The open one is still running.':
      'Naya sab se upar. Jo khula hai wo abhi chal raha hai.',
  'No period has been settled yet — this is the first one.':
      'Abhi koi period band nahi hua — ye pehla hai.',
  '%s went to the co-founders': '%s saathiyon ko gaya',
  'open': 'khula',
  'closed': 'band',
  'waiting': 'intezaar',

  // ---- Day by day, and the capital ----
  'Day by day': 'Roz ba roz',
  'Week by week': 'Hafta ba hafta',
  'In': 'Aaya',
  'Out': 'Gaya',
  'Best day: %s, %s': 'Sab se achha din: %s, %s',
  'Best week: the one from %s, %s': 'Sab se achha hafta: %s se, %s',
  'What the co-founders have in': 'Saathiyon ka lagaya hua',
  'No co-founders yet.': 'Abhi koi saathi nahi.',
  'put in from their own pocket': 'apni jeb se daala',
  'incl. %s left in from profit': 'is me %s munafe ka chhora hua',
  'Total capital': 'Kul sarmaya',
  'Taken out so far': 'Ab tak nikala',

  // ---- Settling the period ----
  'Settle %s': '%s ka hisaab',
  'Freeze %s?': '%s ko jama den?',
  'Send': 'Bhej den',
  'Send to co-founders': 'Saathiyon ko bhejen',
  'Sent. Waiting on the co-founders.': 'Bhej diya. Ab saathiyon ka intezaar.',
  'Could not send it. %s': 'Bhej nahi saka. %s',
  'Receivables': 'Baqaya',
  'Receivables kept': 'Baqaya shamil',
  'Uncollected receivables': 'Jo wasool nahi hua',

  // ---- Advances the farm is holding ----
  'Advances held': 'Advance jo rakha hua hai',
  'Advances paid out': 'Advance jo diya hua hai',
  // The four marks against the headings on the entry form. Reached through
  // EntryKind.label, which the word checker cannot see, so they are written
  // in here by hand.
  'Earnings': 'Kamai',
  'Cost': 'Kharcha',
  'Only cash': 'Sirf cash',
  'Remove': 'Hatayen',
  'Removed.': 'Hata diya.',
  'Remove this?': 'Ise hatayen?',
  'Remove a loan that was handed over?': 'Jo loan de diya gaya, use hatayen?',
  'No money ever went through this one, so there is nothing to lose.':
      'Is mein se kabhi koi paisa guzra hi nahi, to khone ko kuch nahi.',
  'This takes the arrangement off the list. The money is not touched — it really did leave the farm, and the ledger keeps saying so. If the whole thing was a mistake, delete those entries in Accounts instead.':
      'Ye sirf arrangement list se hataata hai. Paise ko haath nahi lagta — wo waqai farm se gaya tha, aur ledger yehi kehta rahega. Agar poori baat hi ghalat thi to wo entries Accounts mein ja kar delete karen.',
  'money that belongs to customers, and goes back when a contract ends':
      'ye customer ka paisa hai, contract khatam hone per wapas jata hai',
  'Advance the farm is holding': 'Advance jo farm ke paas para hai',
  'It belongs to them, not the farm. It goes back when they stop.':
      'Ye un ka paisa hai, farm ka nahi. Jab wo chhoren ge, wapas jayega.',

  // ---- The statement ----
  //
  // Debit, credit and balance stay in English on purpose. Every bank in
  // Pakistan prints them that way, so a customer handed this page has read
  // these three words a hundred times before.
  'Statement': 'Statement',
  'Statement of account': 'Khaate ka statement',
  'Cash book': 'Rozcha',
  'Char Yar Dairy Farm': 'Char Yar Dairy Farm',
  'Whose statement?': 'Kis ka statement?',
  'The whole farm': 'Poora farm',
  'All dates': 'Saare din',
  '%s days': '%s din',
  'Which days': 'Kaun se din',
  'Last 30 days': 'Pichhle 30 din',
  '3 months': '3 maheene',
  'A year': 'Ek saal',
  'Pick the days': 'Din chunen',
  'Everything, from the start': 'Shuru se ab tak',
  'Issued': 'Banaya gaya',
  'Account': 'Khaata',
  'Opening': 'Shuru ka baqaya',
  'Date': 'Tareekh',
  'Name': 'Naam',
  'Entered by': 'Entry ki',
  'Debit': 'Debit',
  'Credit': 'Credit',
  'Total debit': 'Kul debit',
  'Total credit': 'Kul credit',
  // 'Balance' is in the common words at the top of this table.
  'The farm owes': 'Farm ko dena hai',
  'Nothing in these days.': 'In dinon me kuch nahi.',
  'Send as PDF': 'PDF bhejen',
  'Send as picture': 'Tasveer bhejen',
  'Could not make the PDF. %s': 'PDF nahi ban saki. %s',
  'Could not make the picture. %s': 'Tasveer nahi ban saki. %s',
  // ---- Every heading on the entry form ----
  //
  // The picker calls l.t(category) with the name arriving as a variable, so
  // the word checker — which reads literals out of the source — never saw
  // any of these. The whole vocabulary of the app's most-used screen was
  // sitting in English in the middle of a Roman Urdu list. A test in
  // categories_test.dart walks the lists themselves now, so it cannot
  // happen again.
  // Butter and cream came off the list — the farm does not trade them.
  // Their words stay, because an old entry written under either of them
  // still has to read in Roman Urdu wherever it is shown.
  'Butter': 'Makhan',
  'Cream': 'Balai',
  'Khoya': 'Khoya',
  'Paneer': 'Paneer',
  'Dahi': 'Dahi',
  'Lassi': 'Lassi',
  'Cattle sale': 'Janwar ki sale',
  'Dung / manure': 'Gobar aur khaad',
  'Other sale': 'Koi aur sale',
  'Fodder / feed': 'Wanda aur chara',
  'Milk bought in': 'Doosre farm se doodh khareeda',
  'Vet & medicine': 'Dawai aur daaktar',
  'Food & kitchen': 'Khana aur kitchen',
  'Salaries': 'Tankhwah',
  'Salary advance': 'Tankhwah ka advance',
  'Rent': 'Kiraya',
  'Utilities (bijli, gas, pani)': 'Bijli, gas, pani',
  'Transport': 'Transport',
  'Repairs': 'Marammat',
  'Cattle purchase': 'Janwar ki khareed',
  'Equipment': 'Machinery aur saman',
  'Other purchase': 'Koi aur khareed',
  'Loan repayment': 'Loan ki qist',
  // Headings the app writes for itself. Never on the form, but they are
  // read on statements, in the ledger and on the Sheet just as often.
  'Khaata receipt': 'Khaate ki wasooli',
  'Profit share': 'Munafe ka hissa',
  'Cattle write-off': 'Janwar books se nikala',
  'Founder loan': 'Founder ko diya loan',
  'Given up on — not coming back': 'Chhor diya — ab nahi aana',
  'Handed to a co-founder': 'Co-founder ko diya',
  'Taken from a co-founder': 'Co-founder se liya',

  // Correcting an entry that was written wrong.
  'Correct this entry': 'Is entry ko theek karen',
  'Corrections': 'Durustiyan',
  'Save the correction': 'Durusti mehfooz karen',
  'Entry corrected': 'Entry theek kar di',
  'What was written down, not what happened. Everything you change is kept on the entry with your name against it.':
      'Jo likha gaya tha wo, na ke jo hua tha. Aap jo bhi badlen wo '
      'entry par aap ke naam ke saath mehfooz rehta hai.',
  'This entry belongs to %s, which is already settled. Nothing in a settled period can be corrected — the profit was worked out from it and shared. Put the correction in the open period as a new entry.':
      'Ye entry %s ki hai, jo band ho chuka hai. Band mahine mein kuch '
      'theek nahi ho sakta — us ka munafa nikal kar bant chuka hai. '
      'Durusti khule mahine mein nayi entry ke taur par daalen.',
  // The activity log, and the list inside it that answers who has been
  // back over the books. The kind of each line is passed as a variable,
  // which the word checker cannot see — a test walks the enum instead.
  'Changes to entries': 'Entriyon mein tabdeeliyan',
  'Who has changed what': 'Kis ne kya badla',
  '%s in all': 'kul %s',
  '%s times': '%s bar',
  'Counted out of the lines below. Every one of them says which entry it was and what moved.':
      'Neeche wali lines se gina gaya. Har line batati hai kaun si entry '
      'thi aur us mein kya badla.',
  'Nobody has gone back over an entry. Everything on the books is as it was first written.':
      'Kisi ne koi entry dobara nahi chhui. Kitaab mein sab waisa hi hai '
      'jaisa pehle likha gaya tha.',
  'Nothing has been changed after it was written.':
      'Likhe jaane ke baad kuch nahi badla gaya.',
  'Nothing logged yet.': 'Abhi tak kuch record nahi hua.',
  'Login': 'Login',
  'Transaction': 'Entry',
  'Correction': 'Durusti',
  'Entry deleted': 'Entry hatai gayi',
  'Month close': 'Mahina band',
  'Udhaar': 'Udhaar',
  // Giving up on money that is not coming back.
  'Give up on %s': '%s chhor dein',
  'Give up on it': 'Chhor dein',
  'Give up on this money?': 'Ye paisa chhor dena hai?',
  '%s written off': '%s chhor diya',
  'Could not write it off. %s': 'Chhora nahi ja saka. %s',
  'For money nobody is going to pay. The entry is settled and what is left of it becomes a cost — the profit drops by it, and no cash moves.':
      'Us paise ke liye jo koi nahi dene wala. Entry poori ho jati hai aur '
      'jo bacha wo kharcha ban jata hai — munafa utna kam, aur cash hilta '
      'bilkul nahi.',
  '%s · %s\n\nThe entry is marked settled and this becomes a cost of the open period, so the profit drops by it. No cash moves — it never came. It cannot be undone except by entering it again as a fresh sale.':
      '%s · %s\n\nEntry poori likh di jaegi aur ye khule mahine ka kharcha '
      'ban jaega, to munafa utna kam ho jaega. Cash nahi hilta — wo aaya hi '
      'nahi tha. Wapas sirf nayi sale daal kar hi ho sakta hai.',

  // Whose hands the farm's cash is in.
  'Who is holding the money': 'Paisa kis ke paas hai',
  '%s people': '%s log',
  '%s taken in · %s handed out': '%s liya · %s diya',
  'in their hand': 'un ke paas hai',
  'farm owes them': 'farm ne dena hai',
  'In their hands': 'Un ke haath mein',
  'Out of their pockets': 'Un ki apni jeb se',
  'Nobody named': 'Naam nahi likha',
  'Nobody has handled any money yet. Every entry asks who took it in or handed it over, and that is what this is counted from.':
      'Abhi tak kisi ne paisa handle nahi kiya. Har entry poochhti hai kis '
      'ne liya ya diya, isi se ye hisab banta hai.',
  'Taken in, less handed out, for every entry with a name against it. Below nothing means they have paid the farm\'s costs out of their own pocket and the farm owes them.':
      'Jitna liya, us mein se jitna diya — har us entry ka jis par naam '
      'likha hai. Sifar se neeche ka matlab hai ke unhon ne farm ka kharcha '
      'apni jeb se kiya aur farm ne un ko dena hai.',
  'Transfer': 'Transfer',
  'Hand cash to somebody': 'Kisi ko paisa dena',
  'Into the farm account': 'Farm k account me jama karo',
  'Nobody is on the wage list yet. More → Wages puts them on it.':
      'Abhi tankhwah ki list per koi ni hy. More → Wages se un ko list per dalo.',
  'Nobody of that name is on the wage list. Put him on it first, under More → Wages.':
      'Is naam ka koi tankhwah ki list per ni hy. Pehly us ko More → Wages me dalo.',
  'Salary slip': 'Tankhwah ki parchi',
  'Switched on, the form holds until it is told. Off, it fills in a sensible answer and trusts whoever is entering to change it.':
      'On ho to form rukta hy jb tk bataya na jae. Off ho to khud ek munasib jawab bhar deta hy aur bharny waly per chorh deta hy k badal le.',
  'What an entry must say': 'Entry me kiya batana zaroori hy',
  'Morning or evening': 'Subah ya shaam',
  'Paid now, or on the account': 'Abhi diya, ya khaty per',
  'Who handled the money': 'Paisa kis k haath laga',
  'A buffalo is milked twice a day. Left unanswered the litres land in neither half.':
      'Bhains din me do bar duhi jati hy. Na bataya jae to litre kisi b taraf ni jate.',
  'Picked for them, an entry that was really on credit goes in as cash whenever nobody looks at the toggle.':
      'Pehly se chuna hoa ho to jo entry asal me udhaar ki thi wo cash me chali jati hy, jb koi us button ko dekhta hi ni.',
  'Money that moved with no name against it cannot be asked about a month later.':
      'Jis paisy per kisi ka naam na ho, us k bare me mahiny baad koi poch b ni sakta.',
  'Pick one — cash now, or on the account.':
      'Ek chuno — abhi cash, ya khaty per.',
  'Has it been paid? Pick one first.': 'Paisa diya gaya hy? Pehly ye batao.',
  'Which milking? A buffalo is milked twice a day, and left unanswered the litres land in neither half.':
      'Kon si duhai? Bhains din me do bar duhi jati hy, aur na bataya jae to litre kisi b taraf ni jate.',
  'This one is needed. Money that moved with no name against it cannot be asked about a month later.':
      'Ye zaroori hy. Jis paisy per kisi ka naam na ho, us k bare me mahiny baad koi poch b ni sakta.',
  'Tag number': 'Tag number',
  'What is written on her tag': 'Jo us k tag per likha hy',
  'Leave it blank and the app will give her one.':
      'Khali chorh do to app khud ek de degi.',
  'Farm assets': 'Farm ki milkiyat',
  'What the farm keeps': 'Jo farm k paas rehta hy',
  '%s entries · %s on this page': '%s entries · is safhy per %s',
  'A share follows what a man is in for, not what has arrived — so it is settled the day he says it and does not creep up as he pays.':
      'Hissa us baat se chalta hy k aadmi ne kitna dene ka keh rakha hy, us se ni k kitna aa chuka — is liye wo usi din tay ho jata hy aur baad me barhta ni.',
  'About': 'App k bare me',
  'Built for this farm and nobody else. Every figure on every screen comes from the entries the four of you write down.':
      'Sirf isi farm k liye banai gai hy. Har safhy ka har figure unhi entries se banta hy jo ap chaaron likhte ho.',
  'How it keeps the books': 'Hisab kis usool per rakhti hy',
  'In for %s': '%s dene hain',
  'Nobody is on the record yet.': 'Abhi record per koi ni hy.',
  'Nothing on anybody\'s record moves without a line saying why, and every line carries a name and a time.':
      'Kisi k record per kuch b bina wajah likhy ni hilta, aur har line per naam aur waqt likha hota hy.',
  'On this phone you are': 'Is phone per ap',
  'The books four friends keep together': 'Chaar doston ka sanjha hisab',
  'The co-founders': 'Founders',
  'This app': 'Ye app',
  'Version': 'Version',
  'What he spends of his own goes onto that promise until it is paid. Over it, the farm owes him the difference and gives it back out of its own account.':
      'Jo wo apni jeb se kharch karta hy wo usi wady me jata rehta hy jb tk wo poora na ho. Us se uper jo ho wo farm us ka dena hy aur apne account se wapas karta hy.',
  'What you may do': 'Ap kiya kar sakte ho',
  'Whatever of the farm\'s money he takes in stands on its own and belongs in the farm account, whatever he has spent of his own.':
      'Farm ka jo b paisa wo leta hy wo alag khara rehta hy aur farm k account me jana hy, chahe us ne apni jeb se kitna hi kharch kiya ho.',
  'Everything, including the figures nobody else may touch':
      'Sab kuch, wo figure b jin ko koi aur nahi chhoo sakta',
  'The books, and the day to day running of the farm':
      'Hisab kitab, aur farm ka rozana kaam',
  'Looks at everything. Changes nothing.':
      'Sab kuch dekhta hy. Kuch nahi badalta.',
  'The round: milk dropped off and money taken at the door':
      'Round: doodh pohanchana aur darwazy per paisa lena',
  'Their own orders and their own khaata': 'Apne orders aur apna khaata',
  'Silent investor': 'Khamosh investor',
  '%s · open now': '%s · abhi khula hy',
  'From': 'Kab se',
  'To': 'Kab tak',
  'Which period': 'Kon sa period',
  'From which day': 'Kis din se',
  'To which day': 'Kis din tak',
  'His account': 'Us ka account',
  'Running cost': 'Chalany ka kharcha',
  'Spent on what the farm keeps': 'Jo farm k paas rehta hy us per laga',
  'Put in by the co-founders': 'Founders ne jo dala',
  'Brought forward': 'Pichla balance',
  'After paying them back': 'Un ko wapas dene k baad',
  'Every rupee in the account is owed back to one of them.':
      'Account ka har rupya un me se kisi ko wapas dena hy.',
  'It owes them more than it is holding. Nothing in this account is the farm\'s until that is paid back.':
      'Jitna farm k pass hy us se ziyada un ka dena hy. Jb tk wo wapas na ho, is account me farm ka kuch b ni.',
  'The farm\'s own, free and clear': 'Farm ka apna, saaf',
  'Their own money, in the farm': 'Un ka apna paisa, farm me',
  'He has not left': 'Wo gaya hi ni',
  'His last month is worked out from these two days. Both of them count as worked.':
      'Us k aakhri mahiny ka hisab inhi do tareekhon se banta hy. Dono din kaam me gintay hain.',
  'Last day': 'Aakhri din',
  'Still here': 'Abhi yahin hy',
  '%s of the old books to square': 'Purany hisab me %s barabar karny hain',
  'Anything taken in after today stands on its own and still has to be paid into the farm account.':
      'Aaj k baad jo b paisa liya jaega wo alag khara rahega aur farm k account me jama karna hoga.',
  'Each of them took this much of the farm\'s money in and paid at least this much of the farm\'s costs back out. Agreeing it here says those were the same notes, so neither owes the other for them.':
      'In me se har ek ne farm ka itna paisa liya aur kam az kam itna hi farm k kharchon me diya. Yahan haan karny ka matlab hy k ye wohi note thy, to ab koi kisi ka maqrooz ni.',
  'Money they took in for the farm and spent on the farm before the rule was settled — the same notes, going out the same day they came in. The books now ask them to pay it in and hand it back, which is two trips to the same place.':
      'Jo paisa unhon ne farm k liye liya aur usool tay hony se pehly farm hi per kharch kar diya — wohi note, usi din aaye usi din gaye. Ab kitab keh rahi hy k pehly jama karao phir wapas lo, jo ek hi jagah k do chakkar hain.',
  'Nothing in the ledger moves. Every entry stays exactly where it is and every balance is still worked out from all of them — this only writes down what the four of you have agreed.':
      'Kitab me kuch ni hilta. Har entry apni jagah rahegi aur har balance un sab se hi banega — ye sirf wo likh raha hy jis per ap chaaron raazi hoie hain.',
  'Said once, with your name on it in the log. Nothing in the ledger moves. Anything taken in after today stands on its own and still has to reach the farm account.':
      'Ek bar kaha jata hy, log me ap k naam k sath. Kitab me kuch ni hilta. Aaj k baad ka liya hoa paisa alag khara rahega aur farm k account tak pohanchna hoga.',
  'Squared': 'Barabar ho gaya',
  'The day it changed hands': 'Jis din haath badla',
  'These were the same rupees': 'Ye wohi paisy thy',
  'They were the same': 'Wohi thy',
  'Were these the same rupees?': 'Kiya ye wohi paisy thy?',
  '%s of it to pay into the farm account':
      'Is me se %s farm k account me jama karny hain',
  '%s a full month': 'Poore mahiny ka %s',
  '%s has left?': '%s chor k chala gaya?',
  '%s to %s': '%s se %s tak',
  '%s wage · %s allowance': '%s tankhwah · %s allowance',
  '%s man': '%s banda',
  '%s men': '%s bandy',
  'A month': 'Mahiny ka',
  'Allowance (Rs)': 'Allowance (Rs)',
  'CNIC': 'Shanakhti card',
  'Every month in wages': 'Har mahiny tankhwahon me',
  'He comes off the wage list from today. His record stays where it is — the months he was paid for are already closed, and a figure whose name has gone is worth nothing to anybody.':
      'Aaj se wo tankhwah ki list se nikal jaega. Us ka record wahin rahega — jin mahinon ki us ne tankhwah li wo band ho chuky hain, aur jis figure ka naam hi gayab ho wo kisi kaam ka ni.',
  'He has left': 'Chala gaya',
  'He is back': 'Wapas aa gaya',
  'Joined': 'Kab se',
  'Mobile': 'Mobile number',
  'No longer here': 'Ab yahan ni hain',
  'Nobody on the wage list yet. Anybody the farm pays every month belongs here — the man who milks, the one who cleans, the one who walks the round.':
      'Abhi tankhwah ki list me koi ni hy. Jis ko b farm har mahiny paisy deta hy wo yahan hona chahiye — doodh nikalny wala, safai karny wala, round per jany wala.',
  'On the wage list': 'Tankhwah ki list per',
  'Or keep %s you are holding': 'Ya jo %s ap k pass hy wohi rakh len',
  'Pay %s from the farm account': 'Farm k account se %s de den',
  'Pay it': 'De do',
  'Put somebody on the wage list': 'Kisi ko tankhwah ki list per dalo',
  'Since %s': '%s se',
  'Take it out of the farm account?': 'Farm k account se nikal len?',
  'The farm pays you %s out of its own account and stops owing it. That is where the farm\'s earnings sit, and it is what the account is for — nothing of anybody else\'s is touched.':
      'Farm apne account se ap ko %s de dega aur us ka dena khatam. Farm ki kamai wahin rehti hy aur account isi liye hy — kisi aur ka kuch ni chhera jata.',
  'The farm\'s own account has %s in it, which is what it is for.':
      'Farm k apne account me %s mojood hain, aur account isi kaam k liye hy.',
  'Wage a month (Rs)': 'Mahiny ki tankhwah (Rs)',
  'Wages': 'Tankhwahain',
  'What is he paid a month?': 'Us ki mahiny ki tankhwah kitni hy?',
  'What they are owed a month, and the two numbers the farm needs to find them again. The salary entry then picks a name off this list and works the figure out from the record rather than from memory.':
      'Kis ko mahiny ka kitna dena hy, aur wo do number jin se farm us ko dobara dhoond sake. Phir tankhwah ki entry isi list se naam uthati hy aur figure record se banati hy, yaad dasht se ni.',
  'Who is this?': 'Ye kon hy?',
  'Working here': 'Yahan kaam kar rahy hain',
  '%s is holding none of the farm\'s cash — he is %s out of his own pocket.':
      '%s k pass farm ka koi paisa ni hy — ulta us ki apni jeb se %s laga hoa hy.',
  'What came in through him has gone out again on the farm\'s costs. Anything he hands over now is his own money, and the farm will owe him that much more.':
      'Jo paisa us k zariye aaya tha wo farm k kharchon me nikal chuka hy. Ab wo jo b dega wo us ka apna paisa hoga, aur farm us ka utna hi ziyada dena ho jaega.',
  'Put into the farm account': 'Farm k account me jama kiya',
  'Taken out of the farm account': 'Farm k account se nikala',
  'Out of %s · into %s': '%s se nikla · %s me aaya',
  'Bought and not yet paid for': 'Khareeda hy, paisa dena baqi hy',
  'Money changing hands': 'Paisa haath badal raha hy',
  'Nothing earned and nothing spent — the farm has as much as it had':
      'Na kuch kamaya na kharch hoa — farm k pass utna hi hy jitna tha',
  'Owed to the co-founders': 'Founders ka farm per',
  'Sold and not yet paid for': 'Becha hy, paisa milna baqi hy',
  'Still to go out': 'Dena baqi',
  'Their own money, spent on the farm': 'Un ka apna paisa jo farm per laga',
  '%s goes onto what they have put in.':
      '%s un k diye hoie paison me shamil ho jaega.',
  '%s is more than they promised, so the farm still owes that back.':
      '%s un k wady se uper hy, wo farm ne un ko wapas dena hy.',
  'Count %s as money put in': '%s ko diya hoa paisa ginwa do',
  'Count it': 'Ginwa do',
  'Count it as money they have put in?':
      'Is ko un ka diya hoa paisa ginwa den?',
  'Counted': 'Gin liya',
  'Each gets a line of his own, dated today. What they are holding of the farm\'s cash comes back to nothing.':
      'Har ek ki apni alag line banegi, aaj ki tareekh se. Farm ka jo paisa un k pass tha wo sifar ho jaega.',
  'Money of their own that the farm has had the use of. Until somebody says so it sits here as a debt the farm owes them, because an entry says who found the money and not whose it was. Counted, it goes against what each of them is in for, and only what is over a man\'s promise stays owed to him.':
      'Un ka apna paisa jo farm k kaam aaya. Jb tk koi na kahy, ye yahan farm k zimmy qarz ban k rehta hy, kyunki entry sirf itna batati hy k paisa kis ne nikala, ye ni k kis ka tha. Ginwa do to har ek k wady me jata hy, aur jo wady se uper ho sirf wo us ka baqi rehta hy.',
  '%s picked': '%s chuni gai',
  '%s entry': '%s entry',
  'Tap a shop to take everything of theirs at once, or single entries. The amount fills itself in. Leave them alone to hand over a plain figure instead.':
      'Puri dukaan ek sath leni ho to us k naam per tap karo, ya alag alag entry per. Amount khud bhar jaegi. Chorh do to sirf ek amount likh k b de sakty ho.',
  '%s · already handed to %s': '%s · pehly hi %s ko de diya',
  'Handed on': 'Aagy diya gaya',
  'Still on its way — it is in nobody\'s hands until %s says he has it.':
      'Abhi raaste me hy — jb tk %s na kahy k mil gaya, kisi k pass ni hy.',
  'This money went to %s on %s.': 'Ye paisa %s ko %s ko gaya.',
  'What %s paid for himself': '%s ne apni jeb se kiya kharcha',
  'What %s took in': '%s ne jo paisa liya',
  'What the farm owes him, entry by entry. Nothing here is settled by this handover: his own spending goes against what he is in for until that is paid in full, and only what is over it is his to take back.':
      'Farm us ka jitna dena hy, entry k hisab se. Is transfer se yahan kuch wapas ni ho raha: us ka apna kharcha pehly us k investment wady me jata hy, aur jo us se uper ho wohi us ko wapas milta hy.',
  'Hand cash over': 'Paisa hawale karen',
  'Money passing between the four of them: taken at the gate by one and kept by another. The farm has exactly as much before and after, so nothing moves except who is answerable for it.':
      'Aapas mein paisa idhar se udhar: gate par ek ne liya, rakha dusre ne. '
      'Farm ke paas pehle bhi utna hi tha aur baad mein bhi — sirf ye badalta '
      'hai ke ab zimmedar kaun hai.',
  'Nothing is earned and nothing is spent. The farm has the same money before and after — this only says whose hands it is in now.':
      'Na kuch kamaya na kuch kharch hua. Farm ke paas paisa utna hi hai — ye '
      'sirf batata hai ke ab kis ke haath mein hai.',
  'Handed over by': 'Kis ne diya',
  'Taken by': 'Kis ne liya',
  'How much (Rs)': 'Kitna (Rs)',
  'Who handed it over, and who took it?': 'Kis ne diya, aur kis ne liya?',
  'How much was handed over?': 'Kitna diya gaya?',
  '%s has %s in hand.': '%s ke paas %s hai.',
  '%s is not holding anything the books know about. That is fine if the money has only just come in.':
      '%s ke paas kitaab ke mutabiq kuch nahi hai. Agar paisa abhi abhi aaya '
      'hai to koi baat nahi.',
  '%s handed to %s': '%s, %s ko de diya',
  'Save the handover': 'Mehfooz karen',
  'Anything worth remembering': 'Jo yaad rakhne layak ho',
  // The four of them funding the farm: what each is in for, what has
  // arrived, and whose money paid for what.
  'To be returned': 'Wapas dena hai',
  'Handed over': 'Haath mein diya',
  'Paid for something': 'Kisi cheez ki adaigi',
  'Already recorded': 'Pehle se darj',
  'Corrected': 'Durusti',
  'In for': 'Wada',
  'Still to come': 'Abhi baqi',
  'Over': 'Zyada diya',
  'Profit kept': 'Munafa rakha',
  'Farm owes him': 'Farm ne dena hai',
  'He put in': 'Us ne diya',
  'His lines': 'Us ki lines',
  'Money in from %s': '%s ka paisa aaya',
  '%s in from %s': '%s, %s se aaya',
  '%s — money in': '%s — jo paisa diya',
  'He has put in %s so far.': 'Ab tak %s de chuka hai.',
  'He is in for %s and has put in %s.': 'Wada %s ka hai aur %s de chuka hai.',
  'In for %s · put in %s': 'Wada %s · diya %s',
  'Put in %s': 'Diya %s',
  '%s still to come': '%s abhi baqi',
  'The farm owes him %s': 'Farm ne us ko %s dena hai',
  'Fill in %s': '%s daal dein',
  'Who took the money?': 'Paisa kis ne liya?',
  'How much went in?': 'Kitna gaya?',
  'Whoever is keeping the farm\'s cash, usually. It goes into their hands on the co-founders page.':
      'Aam tor par wohi jo farm ka cash rakhta hai. Co-founders wale safhe '
      'par us ke haath mein jama ho jata hai.',
  'This money was': 'Ye paisa tha',
  'Which day': 'Kis din',
  'Save it': 'Mehfooz karen',
  'Put in: %s → %s': 'Diya: %s → %s',
  'Put in so far: %s': 'Ab tak diya: %s',
  'Put in %s · still to come %s': 'Diya %s · baqi %s',
  'What %s is in for': '%s ka wada',
  'In for (Rs)': 'Wada (Rs)',
  '%s is in for %s': '%s ka wada %s',
  'His share would be %s%, from %s': 'Us ka hissa %s% hoga, %s par',
  'The share is worked out from this, not from what has arrived — the four of them chose it that way so a share is settled once rather than creeping up with every instalment. Raise it and the share moves from today.':
      'Hissa isi se banta hai, aaye hue paise se nahi — chaaron ne yehi tay '
      'kiya tha, taake hissa ek bar tay ho aur har qist ke saath barhta na '
      'rahe. Barhayenge to hissa aaj se badal jaega.',
  'He has already put in more than that. The share follows his %s, because nobody is given a smaller share than his own money is paying for.':
      'Wo is se zyada de chuka hai. Hissa us ke %s par chalega, kyunki kisi '
      'ko us ke apne paise se kam hissa nahi milta.',
  'Nothing written down yet. Money he hands over, and his share of anything the farm buys, both appear here.':
      'Abhi kuch darj nahi. Jo paisa wo haath mein de, aur farm ki kisi bhi '
      'kharidari mein us ka hissa — dono yahan aate hain.',
  'What this record said before every rupee was given a line of its own. Nobody wrote it; it is what is left over.':
      'Jo is record par pehle se likha tha, jab har rupay ki apni line nahi '
      'rakhi jati thi. Ye kisi ne likha nahi — ye bas bacha hua hai.',
  'taken by %s': '%s ne liya',
  'The farm owes this back': 'Farm ne ye wapas dena hai',
  'Count as investment': 'Investment mein ginen',
  'Counted as his investment': 'Us ki investment mein gin liya',
  'The farm owes it': 'Farm ne dena hai',
  'The farm owes it back now': 'Ab farm ne ye wapas dena hai',
  'Take this line out?': 'Ye line hata dein?',
  'Take it out': 'Hata dein',
  '%s · %s\n\nIt comes off what he has put in, and off the farm\'s cash with it.':
      '%s · %s\n\nJo us ne diya us mein se kam ho jaega, aur saath hi farm '
      'ke cash mein se bhi.',

  // Who paid for one entry.
  'Who paid for this?': 'Is ka paisa kis ne diya?',
  'Paid for by': 'Paisa kis ne diya',
  'Split it between the co-founders in rupees. The entry is not touched — what each of them paid goes onto what he has put into the farm.':
      'Founders ke darmiyan rupayon mein baant dein. Entry ko kuch nahi hota '
      '— har ek ne jo diya wo us ki investment mein chala jata hai.',
  'The farm owes back whatever is marked so.':
      'Jis par likha hai, wo farm ne wapas dena hai.',
  '%s · %s. The entry does not change and is never split — what is written here is whose money paid it.':
      '%s · %s. Entry badalti nahi aur kabhi tooti nahi — yahan sirf ye '
      'likha jata hai ke paisa kis ka tha.',
  'No co-founders on the record yet. Add them first.':
      'Abhi koi co-founder darj nahi. Pehle un ko daalen.',
  'Put against it': 'Is par lagaya',
  'Adds up to the entry exactly.': 'Entry ke barabar poora baith gaya.',
  '%s more than the entry. Take it down before saving.':
      'Entry se %s zyada hai. Mehfooz karne se pehle kam karen.',
  '%s of it is left — that part came out of the farm\'s own cash.':
      '%s abhi bacha hai — wo hissa farm ke apne cash se gaya.',
  'Share it equally': 'Barabar baant dein',
  'Save who paid': 'Kis ne diya, mehfooz karen',
  'Split saved · %s': 'Taqseem mehfooz · %s',
  'The farm would owe him %s': 'Farm ne us ko %s dena hoga',
  // What the farm's own rule does with a co-founder's money.
  'What this does': 'Is ka kya hoga',
  '%s — %s goes onto his investment.':
      '%s — %s us ki investment mein chala jaega.',
  '%s — his promise is already paid, so the farm owes him %s back.':
      '%s — us ka wada pehle hi poora hai, to farm ne us ko %s wapas dena hai.',
  '%s — %s finishes his promise, %s the farm owes him back.':
      '%s — %s se us ka wada poora, aur %s farm ne us ko wapas dena hai.',
  'His promise is already paid, so the farm owes him %s of this back.':
      'Us ka wada pehle hi poora hai, to is mein se %s farm ne us ko wapas dena hai.',
  // Cash handed over, waiting on the other man's word.
  '%s has handed you money': '%s ne aap ko paisa diya hai',
  '%s sent to %s — waiting on him': '%s, %s ko bheja — un ke jawab ka intezar',
  '%s → %s': '%s → %s',
  'On its way': 'Raaste mein',
  'Investment with no line against it': 'Wo investment jis ki koi line nahi',
  'Capital that went in without anything saying where. The farm has the money and the books balance; it is the list above that is short by this much. Write the lines and it comes down to nothing.':
      'Wo investment jo andar to aayi magar kahin likha nahi ke kahan gayi. '
      'Paisa farm ke paas hai aur kitaab barabar hai; bas uper wali fehrist '
      'itni hi kam hai. Lines likh den to ye sifar ho jaegi.',
  'Handed over and not yet acknowledged, so it is in neither pair of hands. It joins the other man the moment he says he has it.':
      'Diya ja chuka hai magar abhi tasdeeq nahi hui, is liye ye kisi ke bhi '
      'haath mein nahi. Jaise hi dusra kahe ke mil gaya, us ke khaate mein '
      'chala jaega.',
  'Until you say so it is in nobody\'s hands — not his and not yours. Nothing has gone into the books yet.':
      'Jab tak aap na kahen, ye kisi ke haath mein nahi — na un ke, na aap ke. '
      'Kitaab mein abhi kuch nahi gaya.',
  'I have it': 'Mil gaya',
  'I did not': 'Nahi mila',
  'Taken in': 'Le liya',
  'Written down': 'Likh diya',
  'You did not get this?': 'Ye aap ko nahi mila?',
  'What happened': 'Kya hua',
  'Nothing goes into the books and the money stays where it was. What you write here is kept on it, and both of you can see it.':
      'Kitaab mein kuch nahi jaega aur paisa wahin rahega jahan tha. Aap jo '
      'yahan likhenge wo is par mehfooz rahega, aur aap dono dekh sakenge.',
  // Taking back money of your own that the farm was holding.
  'The farm owes you %s': 'Farm ne aap ko %s dena hai',
  'You are holding %s of the farm\'s cash. Keep %s of it and the farm stops owing you.':
      'Aap ke paas farm ke %s hain. Un mein se %s rakh lein, phir farm ka '
      'koi qarz baqi nahi rahega.',
  'Keep %s': '%s rakh lein',
  'It stays owed. The card will be back.':
      'Qarz waisa hi rahega. Card phir aa jaega.',
  'Take it out of what you are holding?': 'Jo aap ke paas hai us mein se len?',
  '%s of the farm\'s cash in your hands becomes yours, and the farm stops owing it. Both halves are written down, and the rest of the farm can see it.':
      'Aap ke haath mein farm ke %s aap ke ho jaenge, aur farm ka qarz khatam. '
      'Dono taraf likha jata hai, aur baqi sab dekh sakte hain.',
  'Take it': 'Le lein',
  '%s taken back': '%s wapas le liya',
  'Taken back lately': 'Haal mein wapas liya gaya',
  '%s took back %s': '%s ne %s wapas liya',
  'Money of their own the farm was holding, taken out of farm cash already in their hands. Every one is in the activity log as well.':
      'Un ka apna paisa jo farm ke paas tha, un ke apne haath mein maujood '
      'farm ke cash mein se liya gaya. Har ek activity log mein bhi hai.',

  // The receipt that came with the money.
  'Receipt': 'Receipt',
  'Tap to open it full size.': 'Poori dekhne ke liye click karen.',
  // The strip of accounts, and one account opened out.
  '%s (you)': '%s (aap)',
  'In the farm\'s own keeping': 'Farm ke apne paas',
  'Farm\'s cash on him': 'Farm ka paisa un ke paas',
  'Out of his own pocket': 'Un ki apni jeb se',
  'His own, in the farm': 'Farm mein un ka apna',
  '%s in · %s out': '%s aaya · %s gaya',
  '%s promised': '%s ka wada',
  'Nothing has gone through it yet': 'Abhi is mein se kuch nahi guzra',
  'What has gone through it': 'Is mein se kya guzra',
  '%s after': 'baad mein %s',
  '%s on its way out, waiting on the other man':
      '%s raaste mein hai, dusre ke jawab ka intezar',
  '%s sent to him and not yet acknowledged':
      '%s un ko bheja gaya, abhi tasdeeq nahi hui',
  'Nothing has gone through this account yet. Every entry with this name against it appears here.':
      'Is khaate mein se abhi kuch nahi guzra. Har wo entry jis par ye naam '
      'likha ho, yahan aati hai.',
  // The two charts on the dashboard.
  'Month by month': 'Mahine ba mahine',
  'No period has been settled yet.': 'Abhi koi mahina band nahi hua.',
  'so far': 'ab tak',
  'Made %s this period so far.': 'Is period mein ab tak %s banaya.',
  'Settled periods are drawn from the figures frozen into them. The last column is the period still running, so it is faint — half a month against six whole ones proves nothing.':
      'Band mahine un ke apne jame hue figures se bante hain. Aakhri khamba '
      'chalta hua mahina hai, is liye halka hai — aadha mahina chhe poore '
      'mahinon ke saamne kuch sabit nahi karta.',
  'What the farm is worth': 'Farm ki kul maliyat',
  'Cash — in the box and in their hands': 'Cash — box mein aur haathon mein',
  'Still to come in': 'Jo abhi aana hai',
  'Cattle & equipment': 'Maal mawaishi aur machinery',
  'Owed out — bills, securities, co-founders':
      'Jo dena hai — bills, security, founders',
  // Which day an entry is for, and who may move it.
  'Any day up to today, back or forward. Where it ends up is kept on the entry with the day it came from.':
      'Aaj tak koi bhi din, aage ya peechhe. Jahan jaye wo aur '
      'jahan se aayi thi, dono entry par mehfooz rehte hain.',
  'Anywhere inside this period — %s to today, back or forward. Both days are kept on the entry.':
      'Isi period ke andar kahin bhi — %s se aaj tak, aage ya '
      'peechhe. Dono tareekhen entry par mehfooz rehti hain.',
  'Written in later, on %s. Every figure reads the day above — this is only the day somebody typed it.':
      'Baad mein likhi gayi, %s ko. Har hisab uper wale din se '
      'chalta hai — ye sirf wo din hai jab kisi ne type ki.',
  'For this day · written %s': 'Isi din ki · likhi %s',

  // The two lists that carry one row per rupee.
  'Money received': 'Jo paisa mila',
  'Money paid out': 'Jo paisa diya',
  'Money against an entry written earlier': 'Pehli likhi entry ka paisa',
  'balance owed': 'balance baqaya',
  'balance to pay': 'balance dena hai',

  // Security deposits, called that everywhere now.
  'Security the farm is holding': 'Security jo farm ke paas rakhi hai',
  'Security held': 'Security rakhi hui',
  'Security paid out': 'Security jo di hui hai',
  // Shared with the entry form, which the word checker cannot see into.
  'Qty': 'Miqdaar',
  'Rate / unit': 'Rate fi unit',
  'Total amount (Rs)': 'Kul raqam (Rs)',
  'What for': 'Kis cheez ka',
  'Add the total amount.': 'Kul raqam daalen.',
  'Who is this entry for? Add a party name.':
      'Ye entry kis ke liye hai? Naam daalen.',
  // One entry opened out in full, tapped from the ledger.
  'Settled': 'Paisa aaya ya nahi',
  'Yes, in full': 'Haan, poora',
  '%s so far': 'Ab tak %s',
  'Still to receive': 'Abhi lena hai',
  'How': 'Kis tarah',
  'Received by': 'Kis ne liya',
  'Paid by': 'Kis ne diya',
  'Money moved on': 'Paisa hila',
  'Written on': 'Likha gaya',
  'Someone': 'Koi',
  'Quantity': 'Miqdaar',
  'Note': 'Note',
  // The four security headings. Not "advance": the farm has two real
  // uses for this and both are a deposit against a contract — one it
  // leaves on a rented yard, one a dairy shop leaves with it against a
  // year of milk. Each name says whose money it is, because the farm read
  // two of the old ones as the same thing, and fairly: not one of them
  // said.
  'Security taken': 'Security mili (customer se)',
  'Security given back': 'Customer ki security wapas ki',
  'Security paid': 'Security di (kiraye wali)',
  'Security got back': 'Apni security wapas mili',
  // The words these four used to carry, so an entry written before the
  // change still reads in Roman Urdu wherever it is shown.
  'Advance': 'Advance',
  'Advance returned': 'Advance wapas kiya',
  'Advance paid': 'Advance diya',
  'Advance recovered': 'Advance wasool',
  'Security we are holding': 'Security jo humare paas hai',
  'Security we have with them': 'Security jo un ke paas hai',
  'entries': 'entries',
  'One person’s account, and only theirs — nothing the farm did with anybody else is on it. What they took puts the balance up whether it is paid for or not; money they hand over brings it down. What the farm bought from them runs the other way, and when the balance ends up on that side the foot of the page says so.':
      'Ek bande ka khaata, sirf usi ka — farm ne kisi aur ke saath jo kiya wo '
      'is mein nahi aata. Jo unhon ne liya wo baqaya barhata hai, paisa '
      'aaya ho ya nahi; jo paisa wo den wo baqaya ghatata hai. Jo farm ne '
      'un se khareeda wo ulta chalta hai, aur jab baqaya us taraf nikle to '
      'neeche likha aata hai.',
  'The farm’s cash book. Only what actually moved money is in it, so it opens '
          'at what the co-founders put in and closes at what is in the box today.':
      'Farm ka rozcha. Sirf wo cheezen jin me paisa asal me hila, is liye ye '
      'sarmaye se shuru hota hai aur aaj ke cash per khatam.',

  // ---- The two halves of the ledger ----
  'Still open': 'Abhi baqi hain',
  'Done with': 'Ho chuki hain',
  'Everything here': 'Yahan ki sab entries',

  // ---- Part payments, and the name off the books ----
  '%s in, %s still to come': '%s mila, %s abhi baqi',
  'part paid': 'thora mila',
  'ticked': 'nishan',
  'milk': 'doodh',
  'owed': 'baqi',
  'How much is being handed over': 'Kitna paisa mil raha hai',
  'Leave it empty for all of it — %s': 'Poora lena ho to khali chhor den — %s',
  'Take in %s': '%s wasool karen',
  'Taking it in…': 'Wasool ho raha hai…',
  'to pay': 'dena hai',
  'How much is being paid': 'Kitna paisa diya ja raha hai',
  'Pay %s': '%s ada karen',
  'Paying…': 'Ada ho raha hai…',
  '%s will still be owing to them. The oldest bills are paid first; whatever '
          'is left over stops part way through one, and that is the one the next '
          'payment finishes.':
      '%s abhi un ka baqi rahega. Sab se purane bill pehle ada honge; jo '
      'bachega wo aakhri wale per adhoora reh jayega, aur agli bar wohi '
      'poora hoga.',
  '%s settled, %s still owed': '%s ka hisaab hua, %s abhi baqi',
  'Could not take it in. %s': 'Wasool nahi ho saka. %s',
  '%s will still be owed. The oldest entries are settled first; whatever is '
          'left over stops part way through one, and that is the one the next '
          'payment fills.':
      '%s abhi baqi rahega. Sab se purani entries pehle poori hongi; jo bachega '
      'wo aakhri wali per adhoora reh jayega, aur agli bar wohi pehle '
      'bharegi.',
  'New name — "%s"': 'Naya naam — "%s"',
  'Not written down before': 'Pehle kabhi nahi likha gaya',
  '%s owed': '%s baqi',
  'Change': 'Badlen',

  // ---- Settling a week of credit in one go ----
  '%s not settled yet': '%s abhi baqi hain',
  'Settle several': 'Ek sath hisaab',
  'Tick what they are paying for': 'Jis ka paisa de rahe hain, nishan lagayen',
  '%s ticked': '%s per nishan',
  'All of them': 'Sab per',
  'Clear': 'Nishan hatayen',
  'Mark %s paid': '%s ko paid karen',
  'Settling…': 'Hisaab ho raha hai…',
  '%s settled · %s': '%s ka hisaab ho gaya · %s',
  '%s of %s went through': '%s me se %s ho gaye',
  'Money coming in and money going out have to be settled apart.':
      'Jo paisa aa raha hai aur jo ja raha hai, dono ka hisaab alag karna hoga.',
  'Asked once how the money came, then each entry is settled on its own — so '
          'a part payment marks only what it covers.':
      'Paisa kaise aaya, ye ek hi bar poocha jayega, phir har entry apni jagah '
      'paid hogi — is liye thora paisa den to sirf utni hi entries per '
      'nishan lagega.',

  // ---- Looking up one name or one kind of entry ----
  'Anyone': 'Koi bhi',
  'Anything': 'Kuch bhi',
  'Everybody': 'Sab log',
  'Whose entries?': 'Kis ki entries?',
  'Which kind of entry?': 'Kis qism ki entry?',
  'Nothing by that name.': 'Is naam se kuch nahi mila.',
  'Sold to them, all time': 'Un ko becha, shuru se ab tak',
  'Bought from them, all time': 'Un se khareeda, shuru se ab tak',
  'They still owe': 'Un ke zimme baqi hai',
  'The farm still owes them': 'Farm ke zimme baqi hai',
  'Nothing outstanding either way.': 'Dono taraf kuch baqi nahi.',
  'Paid out to co-founders': 'Founders ko diya',
  'Other money in': 'Doosri aamdani',
  'receipts with no sale booked against them':
      'jo paisa aaya lekin us ki koi sale nahi lagi',
  'Every rupee is accounted for.': 'Har rupay ka hisaab poora hai.',
  '%s is not accounted for. An entry is probably missing, or one has been '
          'typed twice.':
      '%s ka hisaab poora nahi. Ya to koi entry reh gayi hai, ya koi do bar '
      'lag gayi hai.',
  'Who did what': 'Kis ne kya kiya',
  'Cattle & equipment owned': 'Maweshi aur saaman jo farm ka hai',
  'money that turned into animals, not money spent':
      'paisa jo jaanwar ban gaya, kharch nahi hua',
  'their share of the profit': 'unka munafe ka hissa',
  '%s rolled from last time is back in this figure — it was held back then, '
          'so it is shared now.':
      'Pichli bar ka %s is me wapas shamil hai — us waqt rok liya tha, ab '
      'baant diya ja raha hai.',
  'Received %s': '%s ko mila',
  'Paid %s': '%s ko diya',
  "Count as this period's income (share on paper)":
      'Is period ki aamdani ginen (kaaghaz per baanten)',
  'Roll into the next period (share cash only)':
      'Agle period me le jayen (sirf cash baanten)',
  "Each co-founder's share": 'Har saathi ka hissa',
  '%s of cattle & equipment was bought. It is not a cost — the farm owns it — so it is not taken off the profit.':
      '%s ke maweshi aur saman khareede gaye. Ye kharcha nahi — farm ka apna maal hai — is liye munafe se nahi kaata gaya.',
  'Settling in the middle of the month': 'Maheene ke beech me hisaab',
  'Khaata carries on exactly as it is — customers are billed at the end of their month, not now, and nobody gets an extra bill because of this.':
      'Khaata bilkul waisa hi chalega — customers ko un ke maheene ke aakhir me bill jayega, abhi nahi, aur is wajah se kisi ko extra bill nahi milega.',
  'Khaata milk counts as income the day the customer pays for it, so this period holds what has been collected. The rest arrives in the period it is collected in. Nothing is lost; it moves along.':
      'Khaata ka doodh us din aamdani banta hai jis din customer paisa deta hai, is liye is period me wohi hai jo wasool ho chuka. Baqi us period me aayega jis me wasool hoga. Kuch gum nahi hota, aage khisak jata hai.',
  'The figures freeze the moment you send it. Everything sold or spent after this belongs to the next period, whatever the date says — so a co-founder answering in two days sees exactly what you are looking at now.':
      'Bhejte hi figures jam jate hain. Us ke baad jo bhi bika ya kharch hua wo agle period ka hai, tareekh chahe kuch bhi kahe — is liye do din baad jawab dene wale saathi ko bilkul wohi nazar aayega jo abhi aap ko.',
  '%s goes out to %s co-founders to decide on.\n\nFrom this moment the figures cannot change, and every new entry — even one dated today — belongs to the next period.':
      '%s, %s saathiyon ke faisle ke liye ja raha hai.\n\nIs lamhe ke baad figures nahi badal sakte, aur har nayi entry — chahe aaj ki tareekh ki ho — agle period ki hai.',
  'There is nothing to share, so there is nothing to send. Settle once the period has made a profit.':
      'Baantne ko kuch nahi, is liye bhejne ko bhi kuch nahi. Period munafa de le, phir hisaab karen.',
  'This period is at a loss of %s, so there is nothing to share out. Check that every sale is entered — a big one-off buy like cattle will show as a loss in the period you pay for it.':
      'Is period me %s ka ghaata hai, is liye baantne ko kuch nahi. Dekh len ke har farokht likhi gayi hai — maweshi jaisi bari khareed us period me ghaata dikhati hai jis me paisa diya jata hai.',

  'End this period': 'Ye period khatam karen',
  'End it': 'Khatam karen',
  'Settling before the month ends': 'Maheena khatam hone se pehle hisaab',
  'You can settle up on any day you like — the period simply ends here and the next one starts. Khaata is not touched: customers are still billed at the end of their own month, and nobody gets an extra bill because of this.':
      'Aap jis din chahen hisaab kar sakte hain — period yahan khatam aur agla shuru. Khaata is se nahi chherta: customers ko un ke apne maheene ke aakhir me hi bill jayega, aur is wajah se kisi ko extra bill nahi milega.',
  'Nothing to share this time. The period still ends here and the next one opens.':
      'Is dafa baantne ko kuch nahi. Period phir bhi yahan khatam hoga aur agla khul jayega.',
  'This period is %s down, so there is nothing to share out — and nothing '
          'comes off anybody\'s capital either. The shortfall is already in the '
          'cash the next period starts with.\n\nBefore you end it, check every '
          'sale is entered. A big one-off buy like cattle shows as a loss in '
          'the period you pay for it, even though the farm still has the '
          'animal.':
      'Is period me %s ka ghaata hai, is liye baantne ko kuch nahi — aur kisi '
      'ke sarmaye se bhi kuch nahi kata. Ye kami pehle hi us cash me '
      'shamil hai jis se agla period shuru hoga.\n\nKhatam karne se pehle '
      'dekh len ke har farokht likhi gayi hai. Maweshi jaisi bari khareed '
      'us period me ghaata dikhati hai jis me paisa diya jata hai, chahe '
      'jaanwar farm hi ke paas ho.',
  'There is nothing to share, so nobody is asked to decide.\n\nFrom this '
          'moment the figures cannot change, and every new entry — even one '
          'dated today — belongs to the next period.':
      'Baantne ko kuch nahi, is liye kisi se faisla nahi poocha jayega.\n\nIs '
      'lamhe ke baad figures nahi badal sakte, aur har nayi entry — chahe '
      'aaj ki tareekh ki ho — agle period ki hai.',
  'Nothing to hand out': 'Baantne ko kuch nahi',
  'Nothing to share': 'Kuch nahi baantna',
  'This period made no profit, so nobody is being asked to decide anything. Close it and the next period carries on from here.':
      'Is period me munafa nahi hua, is liye kisi se kuch nahi poocha ja raha. Band kar den, agla period yahan se chalta rahega.',
  'Nothing is paid out. The period is finished and filed.':
      'Koi adaigi nahi hogi. Period khatam ho kar record me chala jayega.',

  // ---- The decisions ----
  '%s — decisions': '%s — faisle',
  'All in': 'Sab aa gaye',
  '%s waiting': '%s ka intezaar',
  'Frozen %s. It will not change.': '%s ko jam gaya. Ab nahi badlega.',
  'Frozen %s. This figure will not change.':
      '%s ko jam gaya. Ye figure nahi badlega.',
  'Taking out': 'Nikal rahe hain',
  'Back into the farm': 'Wapas farm me',
  'What each of them wants': 'Har ek kya chahta hai',
  'Share': 'Hissa',
  'Into investment': 'Investment me',
  'Decided': 'Faisla ho gaya',
  'Waiting on you': 'Aap ka intezaar',
  'Decide': 'Faisla karen',
  'Enter after ringing them': 'Phone kar ke yahan likhen',
  'Confirmed by phone and entered by the master.':
      'Phone per confirm hua, master ne likha.',
  'Approve all & close the period': 'Sab manzoor karen aur period band karen',
  'Every share is posted, the withdrawals are entered as payments, and the investments go up. This cannot be undone.':
      'Har hissa lag jayega, nikali hui raqam adaigi ke tor per likhi jayegi, aur investment barh jayegi. Ye wapas nahi hoga.',
  'Waiting on %s. The decision is theirs — ring them, and if they tell you what they want, enter it on their row. It will be recorded as confirmed by phone.':
      '%s ka intezaar hai. Faisla un ka apna hai — phone karen, aur jo wo kahen wo un ki line me likh den. Likha jayega ke phone per confirm hua.',
  'Close %s?': '%s band karen?',
  '%s goes out to the co-founders and %s stays in the farm as investment.\n\nThis cannot be undone from the app.':
      '%s saathiyon ko jayega aur %s investment ban kar farm me rahega.\n\nApp se ye wapas nahi hoga.',
  'Close the period': 'Period band karen',
  '%s closed.': '%s band ho gaya.',
  'Could not close it. %s': 'Band nahi kar saka. %s',
  'Reopen this period': 'Ye period dobara kholen',
  'Reopen it?': 'Dobara kholen?',
  'Reopen': 'Kholen',
  'The figures go back to being worked out and every decision so far is cleared. The co-founders will have to choose again.':
      'Figures dobara bante hain aur ab tak ke sab faisle mit jate hain. Saathiyon ko dobara chunna hoga.',
  'Puts the figures back to being worked out, and clears every decision. Only for a period sealed by mistake — nothing has been paid yet at this stage.':
      'Figures dobara banne lagte hain aur har faisla mit jata hai. Sirf us period ke liye jo galti se jam gaya ho — is marhale tak koi adaigi nahi hui hoti.',
  'Could not reopen it. %s': 'Dobara nahi khol saka. %s',

  // ---- A co-founder's own share ----
  '%s share': '%s ka hissa',
  '%s is settled': '%s ka hisaab ho gaya',
  'Your share. Say how much of it you want to take out — the rest is added to your investment. Nothing moves until every co-founder has answered.':
      'Aap ka hissa. Batayen kitna nikalna hai — baqi aap ki investment me jama ho jayega. Jab tak har saathi jawab na de, kuch nahi hoga.',
  'Tap to change it until the master closes the period.':
      'Master ke period band karne tak dabakar badal sakte hain.',
  'Entered by the master after speaking to you. Tap to change it while the period is still open.':
      'Master ne aap se baat kar ke likha. Period khula hai, dabakar badal sakte hain.',
  'You take out': 'Aap nikal rahe hain',
  'Stays as investment': 'Investment me rahega',
  'How much do you want to take out?': 'Kitna nikalna chahte hain?',
  'Take nothing': 'Kuch nahi',
  'Take all of it': 'Poora nikal len',
  'Your share is only %s — you cannot take more than that.':
      'Aap ka hissa sirf %s hai — is se zyada nahi nikal sakte.',
  'Taking the whole share. Nothing goes to investment.':
      'Poora hissa nikal rahe hain. Investment me kuch nahi jayega.',
  '%s is added to your investment, so your share of the next period goes up.':
      '%s aap ki investment me jama hoga, is liye agle period me aap ka hissa barh jayega.',
  'Entering this for someone else': 'Ye kisi aur ke liye likh rahe hain',
  'Only do this after speaking to %s. It will be saved as confirmed by phone, with your name on it, and they will be told what was entered.':
      'Ye sirf %s se baat karne ke baad karen. Ye phone per confirm shuda likha jayega, aap ke naam ke saath, aur unhen bata diya jayega ke kya likha gaya.',
  'Save what they told you': 'Jo unhon ne kaha wo save karen',
  'Confirm my decision': 'Mera faisla pakka karen',
  'Save for %s?': '%s ke liye save karen?',
  'Confirm?': 'Pakka?',
  '%s out, %s into investment.': '%s bahar, %s investment me.',
  'Saved': 'Save ho gaya',
  'Saved.': 'Save ho gaya.',
  'Could not save it. %s': 'Save nahi ho saka. %s',
  'You can change this until the master closes the period. After that it is final.':
      'Master ke period band karne tak badal sakte hain. Us ke baad final hai.',
  'There is nothing to decide right now. The master will send the figures when the period is settled.':
      'Abhi faisla karne ko kuch nahi. Period ka hisaab hote hi master figures bhej dega.',

  // ---- What the farm runs ----
  'What the farm runs': 'Farm me kya kya chal raha hai',
  'Selling': 'Farokht',
  'Online orders': 'Online orders',
  'Shop, cart, and orders going out to doors':
      'Shop, cart, aur darwazon tak jane wale orders',
  'Daily milk on account, billed once a month':
      'Rozana khaate per doodh, maheene me ek bill',
  'Out on the round': 'Round per',
  "The rider's work": 'Rider ka kaam',
  'Round, spot sale, handover, collection':
      'Round, spot sale, handover, wasooli',
  'Online orders and khaata are both off, so there is nothing for a rider to take out. Switch one of them on and this comes back by itself.':
      'Online orders aur khaata dono band hain, is liye rider ke le jane ko kuch nahi. Koi ek chalu karen, ye khud wapas aa jayega.',
  'Animals, tags, milk yield, vet visits':
      'Jaanwar, tag, doodh, doctor ke chakkar',
  'Books': 'Hisaab kitaab',
  'Entries, accounts, reports, closing a period':
      'Entry, hisaab, report, period band karna',
  'The books always run. Everything else can be switched off; the farm still has to know what it has.':
      'Hisaab hamesha chalta hai. Baqi sab band ho sakta hai; farm ko phir bhi pata hona chahiye us ke paas kya hai.',
  'What switching off does': 'Band karne se kya hota hai',
  'The tab disappears from every phone on the farm and the notifications stop. Nothing is deleted — every khaata, order and bill stays exactly where it is, and comes back untouched when you switch it on again.':
      'Wo tab farm ke har phone se ghayab ho jata hai aur us ki ittila band ho jati hai. Kuch mitta nahi — har khaata, order aur bill jahan hai wahin rehta hai, aur dobara on karne per jaisa tha waisa hi aa jata hai.',
  'Only you can see this screen. Co-founders, riders and customers have no such setting.':
      'Ye safha sirf aap dekh sakte hain. Saathiyon, rider aur customers ke paas aisi koi setting hai hi nahi.',
  'Switch the round off too?': 'Round bhi band kar den?',
  'With neither online orders nor khaata running there is nothing for the rider to take out, so the round, spot sales, the handover and the collection screens all go with it.\n\nNothing is deleted. It all comes back when you switch a delivery channel on again.':
      'Na online orders chal rahe hain na khaata, to rider ke le jane ko kuch nahi. Is liye round, spot sale, handover aur wasooli — sab saath jayenge.\n\nKuch mitta nahi. Koi ek chalu karte hi sab wapas aa jayega.',
  'Switch off': 'Band karen',
  'Could not save that. %s': 'Ye save nahi ho saka. %s',

  // ---- Language and account ----
  'The whole app reads in this language — bills, alerts and reports too. It is yours alone; nobody else on the farm changes with it.':
      'Poori app isi zubaan me parhi jayegi — bill, ittila aur report bhi. Ye sirf aap ki hai; farm per kisi aur ka kuch nahi badalta.',

  // ---- The round ----
  '%s khaata houses done': '%s khaata ghar ho gaye',
  '%s still to collect from orders': 'Orders se %s abhi wasool karna hai',
  'This round is done.': 'Ye round poora ho gaya.',
  '%s still to go on the %s round.': '%s round me %s abhi baqi hain.',
  'morning': 'subah wale',
  'evening': 'sham wale',
  'Show all': 'Sab dikhayen',
  'Only left (%s)': 'Sirf baqi (%s)',
  '%s orders are waiting for a co-founder to approve. They appear here as soon as that happens.':
      '%s orders kisi saathi ki manzoori ka intezaar kar rahe hain. Manzoori milte hi yahan aa jayenge.',
  '%s orders are waiting for a co-founder to approve. They reach the round after that.':
      '%s orders kisi saathi ki manzoori ka intezaar kar rahe hain. Us ke baad round per aayenge.',
  '%s orders are for later days.': '%s orders aage ke dinon ke hain.',
  'Nothing on this round. Khaata customers appear here every day once a co-founder approves them, and shop orders appear on the days the customer asked for.':
      'Is round per kuch nahi. Khaata customers saathi ki manzoori ke baad roz yahan aate hain, aur shop ke orders un dinon aate hain jo customer ne chune the.',
  'What is coming. Milk is marked delivered on the round, where the day and the money are.':
      'Kya kya aa raha hai. Doodh round per delivered mark hota hai, jahan din aur paisa dono hain.',
  'Undo this delivery?': 'Ye delivery wapas karen?',
  '%s comes back out of the books, and the day goes back on the round. The entry stays in the log marked deleted.':
      '%s hisaab se wapas nikal jayega aur wo din dobara round per aa jayega. Entry record me mitayi hui likhi rahegi.',
  'Undo it': 'Wapas karen',
  'Undone': 'Wapas ho gaya',
  'Could not undo it. %s': 'Wapas nahi kar saka. %s',
  '#%s delivered': '#%s pohanch gaya',
  'Ready': 'Tayyar',
  'Nothing to collect': 'Kuch wasool nahi karna',
  'Collect %s': '%s wasool karen',
  'Goes on their khaata — billed at month end':
      'Un ke khaate me jayega — maheene ke aakhir me bill',
  'On their khaata.': 'Un ke khaate me.',
  '%s taken.': '%s le liya.',
  'The rider marks this delivered.': 'Ye rider delivered mark karega.',
  'Not yet': 'Abhi nahi',
  'No rate set': 'Rate nahi laga',
  'usually %s L': 'aam tor per %s L',
  'nothing to collect, billed at month end':
      'kuch wasool nahi karna, bill maheene ke aakhir me',
  'Set a rate in Khaata sign-ups before delivering, or this milk is billed at nothing.':
      'Delivery se pehle Naye khaate me rate laga den, warna ye doodh sifar per bill hoga.',
  'Set a rate for %s first, in Khaata sign-ups.':
      'Pehle %s ka rate lagayen, Naye khaate me.',
  'How many litres?': 'Kitne litre?',
  '%s cleared': '%s ka din saaf kar diya',
  'bill raised': 'bill ban gaya',
  'Update': 'Badlen',
  'by %s': '%s ne',

  // ---- Customer ----
  'The farm is not taking orders yet': 'Farm abhi order nahi le raha',
  'Char Yar Dairy Farm has not opened online ordering or monthly khaata accounts yet. You will be able to order here as soon as it does.':
      'Char Yar Dairy Farm ne abhi na online order shuru kiya hai na maheewar khaata. Jaise hi shuru hoga, aap yahin se order kar sakenge.',
  'Cancel order #%s?': 'Order #%s cancel karen?',
  'The farm will not prepare it.': 'Farm ise tayyar nahi karega.',
  'Cancel it': 'Cancel karen',
  'Order #%s cancelled': 'Order #%s cancel ho gaya',
  'Could not cancel it. %s': 'Cancel nahi kar saka. %s',
  'No orders yet. Your first one will show up here.':
      'Abhi koi order nahi. Pehla order yahin nazar aayega.',
  'Nothing on its way right now.': 'Abhi raste me kuch nahi.',
  'Nothing delivered yet.': 'Abhi kuch pohancha nahi.',

  // ---- Rider ----
  'No round today': 'Aaj koi round nahi',
  'The farm has deliveries switched off at the moment, so there is nothing to take out. This screen will fill up again as soon as the master switches them back on.':
      'Farm ne filhal delivery band ki hui hai, is liye le jane ko kuch nahi. Master ke dobara chalu karte hi ye safha phir bhar jayega.',
  'Particulars': 'Tafseel',
  '%s total': '%s ka total',
  'Showing': 'Dikha raha hai',
  'Show everything, paid or not': 'Sab kuch dikhayen, ada ho ya na ho',
  'Feed bought on credit, a buffalo that died, milk still owed for. The running total stops being the cash in the box and becomes the total of what is on the page.':
      'Udhaar per liya hua wanda, mari hui bhains, wo dodh jis ka paisa abhi aana hai. Neeche ka figure phir tijori ka cash nahi rehta — wo us sab ka jorr ban jata hai jo is safhe per hai.',
  // Reaches l.t() through StatementKind, so check_words cannot see it.
  'Every entry, paid or not': 'Har entry, ada ho ya na ho',
  // Reaches l.t() through StatementKind, so check_words cannot see it.
  'Extract': 'Khulasa',
  'Total shown': 'Jo dikhaya gaya, us ka kul',
  '%s still to decide': '%s ka faisla baqi hai',

  // ---- What the co-founders have in ----
  'Put in from their pockets': 'Apni jeb se lagaya',
  'Profit left in the farm': 'Profit jo farm me chhora',
  'Total investment': 'Kul investment',
  // These three reach l.t() through StatementKind, so check_words cannot see
  // them in the source. They are looked up by the same English text all the
  // same, and without them a whole page falls back to English.
  'Capital account': 'Hissa-daari ka khaata',
  'Their stake in the farm': 'Farm me un ka hissa',
  'Every period settled so far': 'Ab tak ke tamam settle shuda period',

  // ---- Writing a category out ----
  'Something else — write it out': 'Koi aur cheez — khud likhen',
  'What is it for?': 'Ye kis cheez ke liye hai?',
  'It will be filed under %s.': 'Ye %s me darj hogi.',
  'Write it out': 'Khud likhen',
  'Tubewell repair, trolley, mazdoori…':
      'Tubewell marammat, trolley, mazdoori…',
  'already there': 'pehle se maujood',
  'Use this': 'Yehi rakhen',
  '"%s" is already being used': '"%s" pehle se istemal ho raha hai',
  'It is already in use under %s. If that is where this belongs, go back and write it there — the summary keeps one word in one place. Make it here as well only if it is genuinely a different thing.':
      'Ye pehle se %s ke neeche istemal ho raha hai. Agar is ka asal maqam wahi hai to wapas ja kar wahan likhen — summary ek lafz ko ek hi jagah rakhti hai. Yahan bhi tabhi banayen jab ye waqai alag cheez ho.',
  'Make it here anyway': 'Phir bhi yahan banayen',
  'What kind of thing is "%s"?': '"%s" kis kism ki cheez hai?',
  'A buffalo, a machine, a trolley the farm bought — it still owns them afterwards, so the cash moved and the profit did not. Wanda, tankhwah, bijli and marammat are spent and gone, and they do come off the profit.':
      'Bhains, machine, ya trolley jo farm ne khareedi — baad me bhi farm ki milkiyat rehti hai, is liye cash nikla magar profit kam nahi hua. Wanda, tankhwah, bijli aur marammat kharch ho kar khatam — ye profit se kat-ti hain.',
  'The farm keeps it': 'Farm ke paas rahegi',
  'Spent and gone': 'Kharch ho gaya',
  // ---- Settling up, version 2 ----
  'How much goes out?': 'Kitna bahar jayega?',
  'The same for all four. Whatever is left stays in the farm, in each of their names — it buys the next buffalo, and it is still theirs.':
      'Chaaron ke liye ek jaisa. Jo bache wo farm me rahega, har ek ke naam per — us se agli bhains aayegi, aur wo phir bhi un ki hai.',
  'Nothing out': 'Kuch bahar nahi',
  'Going out': 'Bahar ja raha hai',
  'Staying in the farm': 'Farm me reh raha hai',
  'What each of them gets': 'Har ek ko kya milta hai',
  'Frozen': 'Jam chuka',
  'Lost this period': 'Is period me nuqsan',
  'Their share of the loss': 'Nuqsan me un ka hissa',
  'This period lost money, so there is nothing going out. The loss is split the same way a profit would be and comes off what each of them has kept in the farm — a bad month belongs to all four, the same as a good one.':
      'Is period me nuqsan hua, is liye bahar kuch nahi ja raha. Nuqsan usi tarah baanta jata hai jaise munafa, aur har ek ne jo farm me rakha hai us me se katta hai — bura mahina bhi chaaron ka hai, achhe ki tarah.',
  'What goes out is entered as a payment, what stays in goes to each of their profit accounts, and the other three are shown the figures. This cannot be undone.':
      'Jo bahar jata hai wo payment ki entry banti hai, jo rehta hai wo har ek ke profit khaate me jata hai, aur baqi teeno ko figures dikha diye jate hain. Ye wapas nahi hoga.',
  'The loss is posted to all four accounts and the period is filed. This cannot be undone.':
      'Nuqsan chaaron ke khaaton me darj ho jayega aur period band ho jayega. Ye wapas nahi hoga.',
  'The loss of %s goes onto all four accounts, split the way a profit would be.\n\nThis cannot be undone from the app.':
      '%s ka nuqsan chaaron ke khaaton me jayega, usi tarah jaise munafa baantta hai.\n\nApp se ye wapas nahi hoga.',
  'Puts the figures back to being worked out. Only for a period sealed by mistake — nothing has been paid yet at this stage.':
      'Figures dobara nikalne ke liye khul jate hain. Sirf us period ke liye jo ghalti se jam gaya — abhi tak kisi ko kuch diya nahi gaya.',
  'The figures go back to being worked out. Nothing has been paid yet, so nothing is taken back.':
      'Figures dobara nikalne ke liye khul jate hain. Abhi tak kuch diya nahi gaya, is liye kuch wapas bhi nahi lena.',
  'Reopen it': 'Dobara kholen',

  // ---- What a co-founder is shown ----
  'See the figures': 'Figures dekhen',
  'Your share. All of it has stayed in the farm, in your name, and it does not change your share of the farm.':
      'Aap ka hissa. Poora farm me hi raha, aap ke naam per — aur is se farm me aap ka hissa nahi badalta.',
  'Your share. %s of it has been handed over and the rest has stayed in the farm, in your name.':
      'Aap ka hissa. Is me se %s de diya gaya, baqi farm me hi raha, aap ke naam per.',
  'Your share of what the farm lost this period. It has come off what you had kept in the farm.':
      'Is period me farm ko jo nuqsan hua, us me aap ka hissa. Aap ne jo farm me rakha tha us me se kat gaya.',
  'Your share of the loss': 'Nuqsan me aap ka hissa',
  'Your %s of what the farm made this period.':
      'Is period me farm ne jo kamaya, us ka aap ka %s.',
  'The period': 'Period',
  'What the farm made': 'Farm ne kya kamaya',
  'What the farm lost': 'Farm ko kya nuqsan hua',
  'Your share of the farm': 'Farm me aap ka hissa',
  'Handed out this period': 'Is period me diya gaya',
  'Taken off what you had kept': 'Aap ne jo rakha tha us me se kata',
  'Paid out to you': 'Aap ko diya gaya',
  'Kept in the farm, in your name': 'Farm me raha, aap ke naam per',
  'Kept in the farm': 'Farm me raha',
  'Whatever is kept in stays yours. It does not change your share of the farm — that comes from what you have put in out of your own pocket, and only moves when you put in more.':
      'Jo farm me rehta hai wo aap hi ka hai. Us se farm me aap ka hissa nahi badalta — wo us se banta hai jo aap ne apni jeb se lagaya, aur tabhi badalta hai jab aap aur lagayen.',
  'A month that loses money is shared the same way a month that makes it — your part of it comes off what you have kept in the farm. Nothing is hidden and nothing is carried quietly.':
      'Jis mahine nuqsan ho wo usi tarah baanta jata hai jis tarah kamai — aap ka hissa us me se katta hai jo aap ne farm me rakha hai. Kuch chhupaya nahi jata aur kuch chup chaap aage nahi le jaya jata.',
  'I have seen this': 'Maine ye dekh liya',
  'It changes nothing about the money. It puts your name and the date against these figures, so nobody has to remember later who was told what.':
      'Is se paison me kuch nahi badalta. Bas in figures ke saath aap ka naam aur tareekh likhi jati hai, taake baad me kisi ko yaad na rakhna pare ke kis ko kya bataya gaya tha.',
  'Noted — thank you.': 'Darj ho gaya — shukriya.',
  'Seen': 'Dekh liya',
  'New': 'Naya',
  'You saw this on %s.': 'Aap ne ye %s ko dekha tha.',
  'That period is no longer here.': 'Wo period ab yahan nahi hai.',
  '%s — your share': '%s — aap ka hissa',
  '%s — settling up': '%s — hisaab chukta',
  'A loss': 'Nuqsan',
  '%s is open again.': '%s dobara khul gaya.',
  '%s goes out to the co-founders and %s stays in the farm in their names.\n\nThis cannot be undone from the app.':
      '%s saathiyon ko ja raha hai aur %s farm me un ke naam per reh raha hai.\n\nApp se ye wapas nahi hoga.',
  // ---- What the cash is spoken for ----
  'Of that, the co-founders': 'Us me se saathiyon ka',
  'profit they have earned and left in the farm':
      'un ka kamaya hua profit jo farm me hi chhora',
  'Lent to co-founders': 'Saathiyon ko qarz diya',
  'out of the cash, and still owed to the farm':
      'cash me se nikla, aur abhi farm ko wapas aana hai',

  // ---- Qarz ----
  'Ask the farm for a loan': 'Farm se qarz maangen',
  'How much': 'Kitna',
  'Over how many months': 'Kitne mahinon me',
  '%s a month': '%s mahana',
  'over %s months · %s a month': '%s mahinon me · %s mahana',
  'Taken off your share when a period is settled. No interest — it is the farm\'s money and you pay back what you took, nothing more.':
      'Period band hone per aap ke hisse me se kat jayega. Koi sood nahi — ye farm ka paisa hai, jitna liya utna hi wapas, us se ek rupiya zyada nahi.',
  'Ask': 'Maangen',
  'Asked. The master will see it.': 'Maang li. Master ko dikh jayegi.',
  'Could not ask. %s': 'Maang nahi saka. %s',
  'Waiting for the master to hand it over.': 'Master ke dene ka intezaar hai.',
  'The cash leaves the farm when you hand it over. It is not a cost and it does not touch anybody\'s profit — it is the farm\'s money, in their pocket, until it comes back.':
      'Aap ke dete hi paisa farm se nikal jayega. Ye kharcha nahi hai aur is se kisi ka profit nahi hilta — ye farm ka hi paisa hai, un ki jeb me, jab tak wapas na aa jaye.',
  'Hand it over': 'De den',
  'Hand %s over?': '%s de den?',
  '%s leaves the farm now and comes back at %s a month out of what they are handed when a period is settled.\n\nIt is not a cost and nobody\'s profit changes.':
      '%s abhi farm se nikal jayega aur %s mahana wapas aayega — us me se jo un ko period band hone per milta hai.\n\nYe kharcha nahi hai aur kisi ka profit nahi badalta.',
  'Handed over.': 'De diya.',
  'Noted.': 'Darj ho gaya.',
  'Paid back': 'Wapas hua',
  'Paid back in full — %s.': 'Poora wapas ho gaya — %s.',
  'Loan': 'Qarz',
  'The whole loan, from the day it was handed over':
      'Poora qarz, jis din diya gaya us din se',
  // These two reach l.t() through StatementKind, where check_words cannot
  // see them.
  'Loan account': 'Qarz ka khaata',
  'Still owed': 'Abhi baqi',
  'The instalment comes off what they are handed when a period is settled. In a month where nothing goes out there is nothing to take it from, so it waits — and they can pay it in themselves any time.':
      'Kist us me se katt-ti hai jo un ko period band hone per milta hai. Jis mahine kuch bahar hi na jaye, us mahine kaatne ko kuch nahi hota, to kist ruk jati hai — aur wo khud kabhi bhi jama kara sakte hain.',
  'They paid some in': 'Un hon ne kuch jama karaya',
  'How much did they pay in?': 'Kitna jama karaya?',
  'Taken in.': 'Le liya.',
  'Could not do it. %s': 'Ye nahi ho saka. %s',
  'Asked for': 'Maanga hua',
  'Running': 'Chal raha hai',
  'Paid off': 'Chukta ho gaya',
  'Not given': 'Nahi diya',
  // ---- Freezing the figures ----
  'Freeze the figures': 'Figures jama den',
  'The figures freeze here. Everything sold or spent after this belongs to the next period, whatever the date says. Nothing is handed out yet — that is the next step, where you say how much of it goes out and how much stays in the farm.':
      'Figures yahin jam jate hain. Is ke baad jo bhi becha ya kharch hua wo agle period ka hai, tareekh chahe jo kahe. Abhi kisi ko kuch diya nahi ja raha — wo agla qadam hai, jahan aap batate hain ke kitna bahar jayega aur kitna farm me rahega.',
  '%s is cut into %s shares and held there.\n\nFrom this moment the figures cannot change, and every new entry — even one dated today — belongs to the next period. Nothing is paid out until you close it.':
      '%s ko %s hisson me kaat kar rakh diya jayega.\n\nIs waqt ke baad figures nahi badal sakte, aur har nayi entry — chahe aaj ki tareekh ki ho — agle period ki hai. Jab tak aap band nahi karte, kisi ko kuch nahi diya jayega.',
  'There is nothing to share this time.\n\nFrom this moment the figures cannot change, and every new entry — even one dated today — belongs to the next period.':
      'Is bar baantne ko kuch nahi hai.\n\nIs waqt ke baad figures nahi badal sakte, aur har nayi entry — chahe aaj ki tareekh ki ho — agle period ki hai.',
  // ---- What a figure is made of ----
  '%s entries, %s between them': '%s entries, sab mila ke %s',
  'Tap any one of them to read the whole entry — the same sheet the ledger opens, with everything written on it.':
      'In me se kisi per bhi dabayen to poori entry khul jayegi — wohi window jo khaate me khulti hai, sab kuch likha hua.',
  'handed to %s': '%s ko de di',
  '%s taken in, less %s handed out': '%s liya, us me se %s diya',
  'less %s on its way to somebody': 'aur %s raaste me hai',
  'farm money taken in, still to be paid into its account':
      'farm ka paisa jo liya, abhi farm ke account me jama karna hai',
  'every entry the four of them have taken money in on':
      'har wo entry jis per in charon me se kisi ne paisa liya',
  'every farm cost one of them paid for himself':
      'farm ka har wo kharcha jo in me se kisi ne apni jaib se diya',
  // ---- The farm's own account on the "who paid" list ----
  'Farm account': 'Farm ka account',
  'whatever is left': 'jo bache',
  'The farm\'s own cash paid this part. Type against a man above and this comes down by it.':
      'Ye hissa farm ki apni cash se gaya. Uper kisi ke saamne likhen to ye utna hi kam ho jayega.',
  'Nothing left for the farm — more has been put against the men above than the entry comes to.':
      'Farm ke liye kuch nahi bacha — uper walon ke saamne entry se zyada likh diya gaya hai.',
  'The four of them paid all of it between them.':
      'Poora kharcha in logon ne aapas me hi diya hai.',
  '%s — %s came out of the farm\'s own cash, so nobody\'s investment moves.':
      '%s — %s farm ki apni cash se gaya, is liye kisi ka investment nahi badalta.',
  // ---- Whose hands the rest of a split goes out through ----
  'Nobody is named on the entry as having handled this, so this much is the farm\'s cash with no pair of hands against it. Put a name on the entry.':
      'Entry per kisi ka naam nahi ke ye kis ne handle kiya, is liye itni farm ki cash bina kisi haath ke pari hai. Entry per naam daal dein.',
  'The farm\'s own account paid this part, and it comes off the farm account. Type against a man above and this comes down by it.':
      'Ye hissa farm ke apne account ne diya, aur farm account hi se katega. Uper kisi ke saamne likhen to ye utna kam ho jayega.',
  'The farm\'s cash, out through %s\'s hands — it comes off what they are holding, not off the farm account. If the farm\'s own account paid it, change who handled the entry to the farm account.':
      'Farm ki cash, %s ke haath se — ye un ke paas jo hai us me se katti hai, farm account se nahi. Agar farm ke apne account ne di hai to entry me "kis ne handle kiya" badal kar Farm account kar dein.',
  '%s — %s of the farm\'s own cash goes out through their hands, so nobody\'s investment moves.':
      '%s — farm ki apni cash me se %s un ke haath se gaya, is liye kisi ka investment nahi badalta.',
  // ---- Working as the farm's own account ----
  'Whose hands': 'Kis ke haath',
  'You are working as the farm account':
      'Aap farm ke account ki taraf se kaam kar rahe hain',
  'Working as the farm account now': 'Ab farm ke account ki taraf se',
  'Working as %s again': 'Dobara %s ki taraf se',
  'Money you handle is the farm\'s. New entries open with the farm account as the hands it passed through, and the accounts page opens on the farm\'s. Your own holding is untouched, and the log still names you.':
      'Jo paisa aap pakren wo farm ka hai. Nayi entry me "kis ne handle kiya" farm ka account aayega, aur accounts ka safha farm ke account per khulega. Aap ke apne paas jo hai wo wese hi rehta hai, aur log me naam aap ka hi aata hai.',
  'Money you handle is your own. Turn this on while you are running the farm\'s account and %s goes back to being just you.':
      'Jo paisa aap pakren wo aap ka apna hai. Jab farm ka account chala rahe hon to ye on kar lein, aur band karte hi %s sirf aap reh jate hain.',
  'paid out more than came in': 'jitna aaya us se zyada diya',
  'The farm\'s own account paid this part, and it comes off the farm\'s balance. Type against a man above and this comes down by it.':
      'Ye hissa farm ke apne account ne diya, aur farm ke balance se hi katega. Uper kisi ke saamne likhen to ye utna kam ho jayega.',
  // ---- Bringing a deleted entry back ----
  'Bring it back': 'Wapas lao',
  '%s is back on the books': '%s wapas kitaab me aa gaya',
  'That entry is no longer there.': 'Wo entry ab mojood hi nahi.',
  'That entry is already back.': 'Wo entry pehle hi wapas aa chuki hai.',
  'Could not bring it back. %s': 'Wapas nahi la sake. %s',
  'Open the entry': 'Entry kholen',
  'Back on the books': 'Wapas kitaab me',
  'Not paid after all': 'Paisa aaya hi nahi',
  'One payment, across %s entries': 'Ek hi payment, %s entries per',
  // check_words cannot see a phrase inside a conditional, so these two
  // are written in by hand. They are one line in the ledger standing for
  // one handful of money.
  'One payment, across %s entries — tap to open':
      'Ek hi payment, %s entries per — kholne ke liye dabayen',
  'One payment, across %s entries — tap to close':
      'Ek hi payment, %s entries per — band karne ke liye dabayen',
  // ---- Correcting one handful of money ----
  'Change this payment': 'Ye payment badlen',
  'What was handed over?': 'Kitna diya gaya tha?',
  'It is laid across what they owe, oldest first — the same as when it was first taken in. Raise it and it reaches further down the days; lower it and it stops sooner. The day stays %s.':
      'Ye un ke baqaya per bichhaya jata hai, sab se purane se shuru — wese hi jese pehli bar liya gaya tha. Barha den to aur agle dinon tak pohnchega; kam kar den to pehle ruk jayega. Tareekh %s hi rahegi.',
  '%s · %s entries settled': '%s · %s entries chukta hueen',
  'Could not change it. %s': 'Badal nahi sake. %s',
  'Less advance against wages': 'Tankhwah ka advance minus',
  '%s was given out as advance against wages. It is not counted as a cost above — the money is lent, and it comes off the wage it was taken against.':
      '%s tankhwah ke advance me diya gaya. Upar is ko kharch nahi gina gaya — ye paisa udhaar hai, aur jis tankhwah per liya gaya us me se kat jayega.',
  'An advance against wages is taken off the costs, because the money is lent — it comes back off the wage, and the wage itself is the cost.':
      'Tankhwah ka advance kharchon me se nikal diya jata hai, kyunke ye paisa udhaar hai — ye tankhwah me se wapas aata hai, aur kharch khud tankhwah hai.',
  '%s of the %s on this entry has already been paid back to %s. Moving it now would leave him owing the farm that much, with nothing on the books saying so.\n\nSettle the refund first, then change whose money it was.':
      'Is entry ke %s me se %s pehle hi %s ko wapas ja chuka hai. Ab is ko hilaya to us ke zimme farm ka utna qarz ban jayega, aur kitaab me kahin likha nahi hoga.\n\nPehle wo wapasi ka hisaab karen, phir naam badlen.',
  '%s of this entry is on %s\'s investment. The name has moved to %s — should the money move with it?\n\nIt comes off his investment and goes onto theirs. Nothing else changes.':
      'Is entry ka %s abhi %s ki investment per hai. Naam badal kar %s ho gaya hai — paisa bhi saath le jayen?\n\nUs ki investment se nikal kar un ki investment me chala jayega. Aur kuch nahi badalta.',
  '%s → %s · %s\n\nNothing in the books moves. A handover writes nothing until the other man says he has the money, so this is only the note between you being torn up.':
      '%s → %s · %s\n\nKitaab me kuch nahi hilta. Handover tab tak kuch likhta hi nahi jab tak dusra na kahe ke paisa mil gaya, is liye ye sirf aap dono ke darmiyan ki parchi phaari ja rahi hai.',
  'Advance against wages': 'Tankhwah ka advance',
  'out of the cash, and coming back off a wage':
      'cash me se nikla, aur tankhwah me se wapas aayega',
  '%s of it': 'is me se %s',
  '%s others': '%s aur',
  'Where it came from': 'Paisa kahan se aaya',
  'Where it went': 'Paisa kahan gaya',
  'Spent on running the farm': 'Farm chalane per kharch hua',
  'The farm is owed %s more than it owes.':
      'Farm ko jitna dena hai us se %s zyada lena hai.',
  'Cattle, equipment and advances are in this list but not in the cost above — the farm still has the one and is still owed the other.':
      'Maweshi, saman aur advance is fehrist me hain magar uper wale kharche me nahi — ek ab bhi farm ke paas hai aur doosra farm ko wapas aana hai.',
  'Nearly all of what was put in is standing in the shed rather than spent. That is why a period can read as a loss while the farm is worth more than it was.':
      'Jo daala gaya us ka lagbhag sab kuch kharch hone ke bajaye sheds me khara hai. Isi liye koi period ghaate ka dikh sakta hai jab ke farm pehle se zyada ka ho chuka hota hai.',
  'Was the money paid?': 'Paisa diya gaya tha?',
  'On the account': 'Khaate per',
  'Money has already been taken against this entry, so this cannot be changed here. Correct that payment in the ledger instead, or say the money never came.':
      'Is entry ke against paisa pehle hi liya ja chuka hai, is liye yahan se ye nahi badal sakta. Us payment ko ledger mein ja kar theek karen, ya kahen ke paisa aaya hi nahi.',
  'The money moved on the day above. Nothing is owed on this entry.':
      'Paisa uper wale din hila tha. Is entry per kuch baqi nahi.',
  'Nothing has been paid on this entry yet. It stands in what is still owed.':
      'Is entry per abhi kuch nahi diya gaya. Ye baqaya mein khari hai.',
  '%s of it has not been paid by anybody yet. It stands in what the farm still owes.':
      'Is mein se %s abhi kisi ne nahi diya. Wo farm ke baqaya mein khara hai.',
  '%s of this entry is still paid by nobody. Leave it, and that much stays owed.':
      'Is entry ka %s abhi kisi ne nahi diya. Aise hi chhor den to utna baqaya rahega.',
  'Every rupee of this entry is accounted for — the farm and the men above have it between them.':
      'Is entry ka har rupya hisaab mein hai — farm aur uper wale bandon ne aapas mein poora kar diya.',
  'More has been put against the farm and the men above than the entry comes to.':
      'Farm aur uper wale bandon per entry se zyada likh diya gaya hai.',
  'The entry — %s of it paid, %s still owed.':
      'Entry — %s diya ja chuka, %s abhi baqi.',
  'The entry — paid in full, nothing owed.':
      'Entry — poora ada ho gaya, kuch baqi nahi.',
  '%s wage · %s allowance (%s)': '%s tankhwah · %s allowance (%s)',
  'What the allowance is for': 'Allowance kis cheez ka hai',
  'Doodh, chai, kamra…': 'Doodh, chai, kamra…',
  'Unit': 'Unit',
  '%s left': '%s baqi',
  '%s paid': '%s diya gaya',
  'Paid in full': 'Poora ada',
  'The month': 'Mahine ka kul',
  '%s of wages · %s still to pay': '%s ki tankhwahein · %s abhi dena hai',
  '%s paid · %s allowance for %s': '%s diya gaya · %s allowance %s ka',
  '%s of it went to his advance, so %s reached his hand':
      'Is me se %s us ke advance me gaya, to %s us ke haath pohncha',
  'Whose month': 'Kis mahine ki',
  'The month he worked, not the day he was handed it. Move it and this wage counts against that month instead — the balance on the entry form follows.':
      'Jis mahine us ne kaam kiya, us din ka nahi jis din use mila. Badal den to ye tankhwah usi mahine me ginegi — entry wale form ka balance saath chalta hai.',
  'If he leaves': 'Agar wo chhor kar jata hai',
  '%s days worked': '%s din kaam kiya',
  '%s · on the farm since %s': '%s · farm per %s se',
  'Wages already paid': 'Tankhwah jo ja chuki',
  'The farm owes him': 'Farm ne us ko dena hai',
  'He has had more than he has worked for': 'Us ne kaam se zyada le liya hai',
  'Square — neither owes the other': 'Barabar — kisi ka kisi per kuch nahi',
  'Hand him %s and his account is closed.':
      'Us ko %s de dein aur us ka khaata band.',
  'Nothing is owed to him. He would have to work %s more days — to %s — for his account to come to nothing, at %s a day.':
      'Us ko kuch nahi dena. Us ka hisaab sifar hone ke liye %s din aur kaam karna hoga — %s tak — %s rozana ke hisaab se.',
  'His account is already square. Nothing is owed either way.':
      'Us ka hisaab pehle hi barabar hai. Dono taraf kuch nahi.',
  'Worked out to today, both ends counted, each month against its own length — so a February worked right through pays the same as an October. Nothing is written down by looking at this.':
      'Aaj tak ka hisaab, dono din gin kar, har mahina apni apni lambai per — to poora February utna hi deta hai jitna October. Ye dekhne se kitaab mein kuch nahi likha jata.',
  'Last working day': 'Aakhri kaam ka din',
  'Move it forward to see what a few more days would do, or back to the day he actually stopped.':
      'Aage barhayen to dekh len ke chand din aur se kya hoga, ya peeche le jayen us din tak jis din wo asal me ruka tha.',
  'Newest first': 'Naya sab se uper',
  'Gathered by name': 'Naam ke hisaab se',
  'Loan instalment taken back': 'Loan ki qist wapas li',
  'Loan still owed': 'Loan abhi baqi',
  'Lend him money': 'Us ko qarz dein',
  'Coming off each month': 'Har mahine kitna katega',
  '%s lent': '%s qarz diya',
  'Whose hands it went out through': 'Kis ke haath se gaya',
  'He still owes %s on an earlier loan.':
      'Us per pehle wale qarz ka %s abhi baqi hai.',
  'Not a cost. The farm still owns it — it is in his pocket rather than in the box — and it comes back off his wages at whatever you take each month.':
      'Ye kharcha nahi. Paisa ab bhi farm ka hai — tijori ke bajaye us ki jeb me — aur us ki tankhwah me se wapas aata hai, jitna aap har mahine kaat len.',
  'What you agreed with him. It is offered on every wage after this, never imposed.':
      'Jo aap ne us se tay kiya. Is ke baad har tankhwah per ye khud bhar jata hai, magar thopa nahi jata.',
  'About %s months at that rate. It is offered on every wage and you may always take less.':
      'Is hisaab se lagbhag %s mahine. Har tankhwah per khud bhar jata hai aur aap hamesha kam bhi le sakte hain.',
  'Loan he still owes': 'Qarz jo abhi baqi hai',
  'Loan coming off this wage': 'Is tankhwah me se qarz',
  'Where the money goes': 'Paisa kahan ja raha hai',
  'Each zone as a share of what came in. The bands are what a dairy usually runs at — a yardstick, not a rule.':
      'Har zone, aane wale paise ka hissa. Band wo hai jahan ek dairy aam tor par chalti hai — paimana, qanoon nahi.',
  'Left over': 'Bacha',
  'Usually %s': 'Aam tor par %s',
  'Over by %s': '%s ziyada',
  'Look here first': 'Pehle yahan dekhein',
  'Every zone is inside its band.': 'Har zone apne band ke andar hai.',
  'Everything else': 'Baqi sab',
  'Trading, not a farm cost — no band for it.':
      'Ye kaarobar hai, farm ka kharch nahi — is ka koi band nahi.',
  'How the farm is doing': 'Farm ka haal',
  'Pace': 'Raftar',
  'vs the stretch before': 'pichli baar ke muqable mein',
  'Nothing before this to compare with':
      'Is se pehle kuch nahi jis se muqabla ho',
  'This stretch lost %s — more went out than came in.':
      'Is arse mein %s ka nuksan hua — jitna aaya us se zyada gaya.',
  'It earned %s, which is %s of everything that came in. Under a sixth is a stretch that ran rather than one that earned.':
      '%s bache, jo kul aamdani ka %s hai. Chhate hissey se kam ka matlab: arsa chala hai, kamaya nahi.',
  'It earned %s — %s of everything that came in. That is a stretch that earned.':
      '%s bache — kul aamdani ka %s. Ye kamane wala arsa hai.',
  'Running cost ate %s of what came in. Past four fifths there is nothing left to share.':
      'Chalane ke kharche ne aamdani ka %s kha liya. Chaar bate paanch se uper kuch bantne ko nahi bachta.',
  '%s is %s past the share a dairy usually keeps it inside. That is the money to go after.':
      '%s us hissey se %s ziyada hai jahan ek dairy ise rakhti hai. Asal paisa yahi hai.',
  '%s better than the stretch before it.': 'Pichli baar se %s behtar.',
  '%s worse than the stretch before it.': 'Pichli baar se %s kam.',
  'Much the same as the stretch before it.': 'Pichli baar jaisa hi hai.',
  '%s is still to come in.': '%s abhi aana hai.',
  '%s is still to go out.': '%s abhi dena hai.',
  '%s is still to go out — more than is coming in.':
      '%s abhi dena hai — jitna aana hai us se zyada.',
  'Read off your own entries, not guessed. Every line here can be checked against the ledger.':
      'Ye sab aap ki apni entries se nikla hai, andaza nahi. Har line ledger se mila kar check ki ja sakti hai.',
  '%s came in. Every share below is of that.':
      '%s aaya. Neeche har hissa isi ka hai.',
  'This month': 'Ye mahina',
  'Audit': 'Audit',
  '%s entries read.': '%s entries parhi gayin.',
  'Nothing is out of place. Every entry adds up, every settlement has something to settle, and the farm holds what the books say it holds.':
      'Koi cheez apni jagah se hati hui nahi. Har entry poori banti hai, har settlement ke peeche us ki apni entry mojood hai, aur farm ke paas utna hi hai jitna kitabon mein likha hai.',
  'This cannot be right': 'Ye sahi nahi ho sakta',
  'Worth a look': 'Ek nazar daal lein',
  'This page only reads. It never changes an entry — a check that can also mend things is a check nobody can trust. Open an entry to correct it yourself.':
      'Ye safha sirf parhta hai, kisi entry ko kabhi nahi badalta — jo check khud cheezen theek bhi kar sakta ho us par bharosa nahi kiya jata. Entry khol kar khud durust karein.',
  '%s more has been taken against this entry than the entry is for.':
      'Is entry ke khilaf us se %s ziyada liya ja chuka hai jitni entry khud hai.',
  'Marked settled, and %s is still owed on it.':
      'Ada shuda likhi hui hai, aur is par %s abhi baqi hai.',
  'This money was taken against an entry that is no longer on the books, so nothing came down by it.':
      'Ye paisa us entry ke khilaf liya gaya jo ab kitabon mein hai hi nahi, is liye koi balance kam nahi hua.',
  '%s more has been settled against this entry than it was ever for.':
      'Is entry ke khilaf us se %s ziyada settle ho chuka hai jitni wo kabhi thi.',
  'Half a handover: one pair of hands went down and no other went up.':
      'Aadha handover: ek haath se paisa gaya aur kisi doosre haath mein aaya hi nahi.',
  '%s more advance has come back off him than was ever handed to him.':
      'Us se %s ziyada advance wapas liya ja chuka hai jitna kabhi diya gaya tha.',
  '%s more has come back off his loan than was ever lent to him.':
      'Us ke qarz mein se %s ziyada wapas liya ja chuka hai jitna kabhi diya gaya tha.',
  'An entry with nobody and nothing on it.':
      'Aisi entry jis par na koi naam hai na koi heading.',
  'Dated after today.': 'Aaj ke baad ki tareekh.',
  'The same name, day, amount and heading more than once. It can be real — but this is the commonest way a figure goes wrong.':
      'Wohi naam, wohi din, wohi raqam aur wohi heading ek se zyada bar. Ho sakta hai asli ho — magar figure sab se zyada isi tarah ghalat hota hai.',
  'What the farm holds is out by %s against what it should hold. It is nearly always one entry typed twice or one never typed at all.':
      'Farm ke paas jo hai aur jo hona chahiye, un mein %s ka farq hai. Aam tor par ya ek entry do bar likhi gayi hai ya ek likhi hi nahi gayi.',
  '%s L on his khaata': '%s L us ke khaate par',
  'Tap to pick a day': 'Din chunne ke liye dabaen',
  'Milk out on khaata': 'Khaate par gaya hua doodh',
  'Delivered and not billed yet. Bill it from Settle days.':
      'Ja chuka hai, bill abhi nahi bana. Settle days se bill bana dein.',
  'Delivered and not billed yet. The days with no rate agreed are litres only — set the rate in Settle days and the money appears here.':
      'Ja chuka hai, bill abhi nahi bana. Jin dinon ka rate tay nahi wo sirf litre hain — Settle days mein rate daalein, paisa yahin aa jayega.',
  'All of it priced': 'Sab ka rate tay hai',
  '%s still waiting on a rate': '%s abhi rate ke muntazir',
  'Not in the figures above. Milk becomes money on the books the day it is billed, and not before.':
      'Uper wale figures mein ye shamil nahi. Doodh kitabon par us din paisa banta hai jis din us ka bill banta hai, us se pehle nahi.',
  'Every figure, worked out twice': 'Har figure, do bar jorr kar',
  'Each one adds up to the same thing from the entries as it does on the page it is shown on.':
      'Har ek entries se jorr kar wohi banta hai jo us safhe par likha hai jahan wo dikhta hai.',
  'These do not. The app shows one figure and the entries come to another — one of the two is wrong, and the entries are usually the honest half.':
      'Ye nahi miltay. App ek figure dikhati hai aur entries doosra banati hain — in do mein se ek ghalat hai, aur aam tor par entries sachi hoti hain.',
  'App says %s · the entries come to %s':
      'App kehti hai %s · entries banati hain %s',
  'out by %s': '%s ka farq',
  'The shares, added up': 'Hissey, jama kar k',
  'Given up on': 'Chhor diya',
  'never coming back': 'kabhi wapas nahi aana',

  // Doosra farm — us ka chalta hua khaata.
  'The other farm': 'Doosra farm',
  'Another farm whose milk goes out with yours — a running account for his milk, his feed and his share of the rent':
      'Doosra farm jis ka doodh aap ke saath jata hai — us ke doodh, wanda aur kiraye ke hissey ka chalta hua khaata',
  'What the other farm is called': 'Doosre farm ka naam',
  'the name the four of you use for it':
      'jo naam aap chaaron istemal karte hain',
  'Save the name': 'Naam mehfooz karein',
  'Put an entry in': 'Entry daalein',
  'A line on the account': 'Khaate ki ek line',
  'This line': 'Yeh line',
  'Every line': 'Har line',
  'All square': 'Hisab barabar',
  'We owe %s': '%s ko dena hai',
  '%s owes us': '%s se lena hai',
  'Owed to him %s · owed by him %s': 'Us ko dena %s · us se lena %s',
  'What it is made of': 'Kis kis cheez ka hai',
  'What it is for': 'Kis cheez ke liye',
  'Which buyer, if it is milk money': 'Kaun sa buyer, agar doodh ka paisa hai',
  'leave this empty if it is not': 'na ho to khaali chhor dein',
  'what the two of you agreed': 'jo aap dono ne tay kiya',
  'from the books': 'kitaab se',
  'taken off by %s': '%s ne hataya',
  'Put it in': 'Daal dein',
  'Save the change': 'Tabdeeli mehfooz karein',
  'Take it off': 'Hata dein',
  'Put it back': 'Wapas laga dein',
  'Take this line off?': 'Yeh line hata dein?',
  'It stays on the page with your name against it, and stops counting towards the balance. Nothing here is ever erased.':
      'Line page par aap ke naam ke saath rahegi, bas hisab mein nahi ginni jaegi. Yahan kuch bhi mitaya nahi jata.',
  'This line came out of the books. It was written from an entry the farm made, so changing it here leaves the two disagreeing — put the entry right instead, unless you mean to overrule it.':
      'Yeh line kitaab se aai hai. Farm ki ek entry se bani thi, to ise yahan badalne par dono ka hisab alag ho jaega. Behtar hai entry ko theek karein, illa ke aap jaan boojh kar us par faisla badalna chahte hain.',
  'Nothing on the account yet. His milk, the feed bought for his cattle, his share of the rent — whatever runs between the farm and %s goes here, and the balance is worked out from it.':
      'Khaate mein abhi kuch nahi. Us ka doodh, us ki gaayon ka wanda, kiraye ka us ka hissa — jo kuch farm aur %s ke darmiyan chalta hai wo yahan aata hai, aur balance usi se nikalta hai.',
  'Could not read the account. %s': 'Khaata nahi parh saka. %s',
  'Could not take it off. %s': 'Hata nahi saka. %s',
  'Could not put it back. %s': 'Wapas nahi laga saka. %s',

  // Khaate ki lines ke naam.
  'We owe him': 'Us ko dena hai',
  'He owes us': 'Us se lena hai',
  'His milk, collected from the buyer': 'Us ka doodh, buyer se wasool hua',
  'Feed bought for his cattle': 'Us ki gaayon ka wanda',
  'His share of the rent': 'Kiraye mein us ka hissa',
  'His share of the advance on the place': 'Jagah ke advance mein us ka hissa',
  "A buyer's security that went to him": 'Buyer ki security jo us ko gayi',
  'Money handed over to him': 'Us ko diya gaya paisa',
  'Money taken from him': 'Us se liya gaya paisa',
  'Something else': 'Koi aur cheez',
  '%s L ours · %s L his': '%s L apna · %s L us ka',

  // Doosra farm — aamdani aur kharch se alag.
  'ours · %s billed': 'apna · %s bill hua',
  'The other farm is out of both: %s of the milk and %s of what was bought':
      'Doosra farm dono se bahar hai: doodh mein se %s aur khareed mein se %s',
  'The entries below are the whole sale. %s of it is the other farm\'s milk and is not in the figure above — the farm collected it and owes it on.':
      'Neeche ki entries poori sale hain. Un mein se %s doosre farm ka doodh hai jo upar wale figure mein nahi — farm ne wo wasool kiya hai aur aage dena hai.',
  'The entries below are the whole bill. %s of it is the other farm\'s and is not in the figure above — the farm paid it and he owes it back.':
      'Neeche ki entries poora bill hain. Us mein se %s doosre farm ka hai jo upar wale figure mein nahi — farm ne wo diya hai aur wo us se lena hai.',

  // Doosre farm se hisab barabar karna — cash chalta hai.
  'Hand money over': 'Paisa de dein',
  'Take money back': 'Paisa wapas lein',
  'Hand money to %s': '%s ko paisa dein',
  'Take money from %s': '%s se paisa lein',
  'The whole of it is %s. Hand over less and the rest stays on his account.':
      'Poora %s hai. Kam dein to baqi us ke khaate par rahega.',
  'He owes %s. Take less and the rest stays on his account.':
      'Us se %s lena hai. Kam lein to baqi us ke khaate par rahega.',
  'Hand over what the farm owes him, and the farm\'s cash goes down by it. His milk was already left out of the month\'s sales, so this is not counted as a cost a second time.':
      'Jo farm ne us ko dena hai wo de dein, aur farm ka cash utna kam ho jaega. Us ka doodh is mahine ki sale mein pehle hi shaamil nahi tha, to ye dobara kharch mein nahi gina jata.',
  'Take back what he owes, and the farm\'s cash goes up by it. His feed was already left out of the month\'s costs, so this is not counted as income.':
      'Jo us se lena hai wo le lein, aur farm ka cash utna barh jaega. Us ka wanda is mahine ke kharch mein pehle hi shaamil nahi tha, to ye aamdani mein nahi gina jata.',
  '%s taken from %s': '%s, %s se le liye',
  'Could not settle it. %s': 'Hisab barabar nahi kar saka. %s',
  'customers\' money, back when a contract ends · and %s more guaranteed for %s, which never came into the box':
      'customers ka paisa, contract khatam hone par wapas · aur %s ki zimedari %s ke liye, jo cash box mein kabhi aaya hi nahi',

  // ---- the salary slip, month by month ----
  '%s due': '%s banta hai',
  '%s due · he was here part of the month, not the %s of a full one':
      '%s banta hai · wo mahine ke kuch din hi tha, poore mahine ke %s nahi',
  '%s more than the month was worth': 'mahine se %s zyada diya gaya',
  '%s of it is allowance': 'is mein %s allowance hai',
  '%s of it is allowance (%s)': 'is mein %s allowance hai (%s)',
  '%s paid · %s still owed': '%s diya · %s baqi',
  '%s paid · nothing owed': '%s diya · kuch baqi nahi',
  '%s · earned since joining': '%s · shuru se ab tak bana',
  'Advances, loans and anything else — the whole ledger, not just his wage':
      'Advance, qarz aur baqi sab — poora khaata, sirf tankhwah nahi',
  'Every entry on his name': 'Us ke naam ki har entry',
  'Everything, from the day he started': 'Sab kuch, pehle din se',
  'Hide the months that are settled': 'Jo mahine poore ho gaye wo chhupa dein',
  'In his hand': 'Us ke haath mein',
  'Nothing on his wage yet.': 'Us ki tankhwah par abhi kuch nahi.',
  'Nothing owed': 'Kuch baqi nahi',
  'Nothing paid against this month': 'Is mahine ke liye kuch nahi diya',
  'Of that, taken back off advances': 'Us mein se advance ki wapsi',
  'Only the months that are short': 'Sirf wo mahine jo kam hain',
  'Taken back off his advance': 'Us ke advance se wapas liya',
  'entered by %s': '%s ne daali',
  'found by its date': 'tareekh se dhoonda',

  // ---- khaata bills ----
  '%s L %s': '%s L %s',
  '%s L ours': '%s L hamara',
  '%s L this month': '%s L is mahine',
  '%s bills not fully paid': '%s bill poore ada nahi hue',
  '%s bills raised': '%s bill ban gaye',
  '%s comes off his khaata, the sale comes off the farm\'s books, and the days it covered go back to waiting — free to be settled and billed again.':
      '%s us ke khaate se nikal jaega, sale farm ki kitab se nikal jaegi, aur '
      'jo din is mein thay wo phir intezar mein chale jaenge — dobara rate '
      'laga kar bill banane ke liye azaad.',
  '%s held · no cash moves': '%s rakha hua · cash kahin nahi jata',
  '%s is fully paid': '%s ka poora hisab ho gaya',
  '%s of %s\'s security is held and %s is owing on this bill. No cash moves: his security goes back and the same figure comes off what he owes.':
      '%s, %s ki security rakhi hui hai aur is bill par %s baqi hai. Cash '
      'kahin nahi jata: us ki security wapas ho jati hai aur utni hi raqam '
      'us ke zimme se kam ho jati hai.',
  '%s of security taken off · %s still owing': 'security se %s kata · %s baqi',
  '%s settled against his security': '%s ka hisab us ki security se ho gaya',
  '%s taken · %s still owing': '%s liya · %s baqi',
  '%s\'s bill undone': '%s ka bill wapas ho gaya',
  'Amount taken (Rs)': 'Kitna liya (Rs)',
  'Bill': 'Bill',
  'Bills raise themselves: each customer as their last delivery of the month is marked, anyone missed at 11 that night, and again when the month is closed. Nobody has to remember — this button is only for sending them early.':
      'Bill khud ban jate hain: har customer ka us ke mahine ke aakhri din '
      'par nishan lagte hi, jo reh jaye wo raat 11 baje, aur phir jab mahina '
      'band hota hai. Kisi ko yaad rakhne ki zaroorat nahi — ye button sirf '
      'jaldi bhejne ke liye hai.',
  'Carried over': 'Pichla baqi',
  'Continue': 'Aage barhein',
  'Could not raise the bills. %s': 'Bill nahi ban sake. %s',
  'Could not record it. %s': 'Likha nahi ja saka. %s',
  'Each khaata customer gets a bill for the milk taken this month, plus anything still owing from before. Running it again is safe — nothing gets billed twice.':
      'Har khaata customer ko is mahine ke liye gaye doodh ka bill milta hai, '
      'aur pehle ka jo baqi hai wo bhi. Dobara chalana mehfooz hai — koi '
      'cheez do baar bill nahi hoti.',
  'Every bill is settled.': 'Har bill ka hisab ho gaya hai.',
  'No bills yet. A bill is raised from the days of milk that have gone out — and only once a rate has been agreed for them, in Settle days.':
      'Abhi koi bill nahi. Bill un dinon ke doodh se banta hai jo ja chuka '
      'hai — aur sirf jab un ka rate tay ho jaye, Settle days mein.',
  'No more than %s can come off this way.':
      'Is tarha %s se zyada nahi kat sakta.',
  'Nothing to bill yet.': 'Abhi bill banane ke liye kuch nahi.',
  'Off the milk of %s — contract ended': '%s ke doodh se — contract khatam',
  'Owing %s': '%s baqi hai',
  'Payment from %s': '%s se wasooli',
  'Raise %s bills': '%s ke bill banayein',
  'Raise bills': 'Bill banayein',
  'Raise bills for %s?': '%s ke bill bana dein?',
  'Still owed to the farm': 'Farm ko abhi milna hai',
  'Still owing': 'Abhi baqi',
  'Take it off his security': 'Us ki security se kaat lein',
  'Take payment': 'Paisa wasool karein',
  'Take the security off this bill': 'Is bill se security kaat lein',
  'Taking less than the full amount is fine — the rest stays on their khaata and shows on the next bill.':
      'Poori raqam se kam lena theek hai — baqi un ke khaate mein reh jata '
      'hai aur agle bill par nazar aata hai.',
  'Undo %s\'s bill?': '%s ka bill wapas karein?',
  'Undo the bill': 'Bill wapas karein',
  'Undo this bill': 'Ye bill wapas karein',

  // Sheet se Samad ka purana hisab andar lana.
  '%s — off the Sheet': '%s — Sheet se',
  'Bring in what the Sheet already had':
      'Jo Sheet mein pehle se tha wo andar lao',
  'Waiting to go in': 'Andar jane ka intezar',
  '%s lines read off the farm\'s own book':
      'Farm ki apni book se %s lines parhi gayin',
  '%s lines in the book · %s already on his account':
      'Book mein %s lines · %s pehle se us ke khaate par',
  'Every line off the Sheet is already on his account. Nothing would be written.':
      'Sheet ki har line pehle se us ke khaate par hai. Kuch nahi likha jayega.',
  'What the farm owes %s': 'Farm %s ko kitna deta hai',
  'What %s owes the farm': '%s farm ko kitna deta hai',
  'Two things the Sheet does not hold': 'Do cheezen jo Sheet mein hain hi nahi',
  'These are not in the list below and will not be written. Put them in by hand once this is done:\n\n· %s':
      'Ye neeche wali list mein nahi hain aur likhi nahi jayengi. Ye kaam hone '
      'ke baad in ko haath se daal dein:\n\n· %s',
  'Every line, as the Sheet has it': 'Har line, jaise Sheet mein hai',
  'already on his account': 'pehle se us ke khaate par',
  'Write all %s': 'saari %s likh do',
  'Writing %s of %s…': '%s likhi, %s mein se…',
  '%s lines written.': '%s lines likh di gayin.',
  'Stopped after %s lines. %s. Nothing already written was touched — run it again and it will carry on from there.':
      '%s lines ke baad ruk gaya. %s. Jo likh chuki thin un ko haath nahi '
      'laga — dobara chalayen to wahin se age chalega.',

  // Tankhwah badalne ka record.
  'His pay changed': 'Us ki tankhwah badli',
  '%s — what he is on now stays on the months he has already worked. Only the days from the date below are on the new figure.':
      '%s — abhi jo tankhwah hai wo un mahinon par waisi hi rahegi jo wo kaam '
      'kar chuka hai. Sirf neeche wali tareekh se agay ke din nayi tankhwah '
      'par honge.',
  'Give the day his month begins and the whole of that month is on the new wage. Give a day inside one and the month is split: the old rate for the days before it, the new rate for the days after.':
      'Jis din us ka mahina shuru hota hai wo tareekh dein to poora mahina nayi '
      'tankhwah par. Mahine ke beech ka din dein to mahina bant jayega: us '
      'se pehle ke din purane rate par, baad ke din naye par.',
  'Basic (Rs)': 'Basic (Rs)',
  'From %s: %s a month, was %s': '%s se: %s mahana, pehle %s tha',
  'That is what he is already on.': 'Wo to abhi bhi wohi hai.',
  'Why (not required)': 'Kyun (zaroori nahi)',
  'what the farm said at the time': 'us waqt farm ne kya kaha tha',
  'Write the change down': 'Tabdeeli likh do',
  '%s is on %s from %s. Nothing before that day moves.':
      '%s ab %s par hai, %s se. Us din se pehle kuch nahi hilta.',
  'From %s': '%s se',
  'From %s — %s': '%s se — %s',

  'his %s · ours %s': 'us ka %s · hamara %s',

  // Lena-dena: dono farm alag alag aur mila kar.
  '%s of it is his': 'is me se %s us ka hai',
  'To collect, both farms': 'Wasool karna hai, dono farm',
  'To pay, both farms': 'Dena hai, dono farm',
  'The farm\'s own': 'Farm ka apna',
  'The farm collects all of it from the buyer. His part goes onto his account the moment it lands.':
      'Farm poora buyer se wasool karta hai. Jaise hi aata hai, us ka hissa us '
      'ke khaate par chala jata hai.',
  'The farm settles all of it with the supplier. His part he owes back, and is already on his account.':
      'Farm poora supplier ko ada karta hai. Us ka hissa wo wapas dega, aur wo '
      'pehle se us ke khaate par hai.',

  // A wage change taken back off
  'Take this change off?': 'Yeh tabdeeli hata dein?',
  'The change dated %s, of %s a month, comes off his record. The '
          'months it was moving go back to the wage that was in force before '
          'it. Nothing that has been paid to him is touched.':
      '%s wali tabdeeli, %s mahana, us ke record se nikal jaye gi. Jo '
      'mahine yeh hila rahi thi wo un se pehle wali salary per wapas chale '
      'jayen ge. Jo us ko di ja chuki hai us ko kuch nahi hota.',
  'Taken off': 'Hata di',
  'Dated wrong? Tap the line to take it off.':
      'Tareekh ghalat lag gai? Line per daba kar hata dein.',

  // A month that has not finished yet
  '%s so far · the month is not finished, a whole one is %s':
      '%s ab tak · mahina abhi poora nahi hua, poore ka %s banta hai',

  // Wages marked for a month none of his runs is named after
  'Marked for a month he has none of':
      'Aise mahine per lagi hai jo us ka hai hi nahi',
  'marked for %s — not counted here': '%s per lagi hai — yahan gini nahi gai',
  'To pay out': 'Dena hai',
  'To take back': 'Lena hai',
  'his milk the farm collected for him': 'us ka doodh jo farm ne wasool kiya',
  'feed, rent, the advance — what the farm laid out':
      'feed, kiraya, advance — jo farm ne diya',
  'The two cancel out — nothing to move either way.':
      'Dono barabar hain — kisi taraf kuch nahi jana.',
  'After that, the farm hands %s this much': 'Us k baad farm %s ko itna dega',
  'After that, %s hands the farm this much': 'Us k baad %s farm ko itna dega',
  'All of it': 'Sab kuch',
  'Both farms': 'Dono farm',
  'Char Yar only': 'Sirf Char Yar',
  'The other farm only': 'Sirf dosra farm',
  '%s only': 'Sirf %s',
  'What is on this page, three ways': 'Is page per jo hy, teen tarah se',
  'Char Yar': 'Char Yar',
  'Both': 'Dono',
  'ours %s · %s %s': 'humara %s · %s %s',
  'To pay him': 'Us ko dena hai',
  'Nothing on this side of the account in these days.':
      'In dinon me khaate ki is taraf kuch nahi.',
  '%s\'s milk, and the money for it': '%s ka doodh, or us ka paisa',
  'Mil chuka — collected': 'Mil chuka',
  'the buyer has paid the farm for it': 'buyer ne farm ko de diya',
  'Milna hai — still out': 'Milna hai',
  'his milk still sitting with a buyer': 'us ka doodh abhi buyer k pass',
  'De chuke — handed to him': 'De chuke',
  'rupees that have actually left the farm': 'paisa jo farm se nikal chuka',
  'Dena hai — payable now': 'Dena hai',
  'out of money the farm is holding, after what he owes':
      'jo paisa farm k pass hy us me se, us ka qarza kaat kar',
  'Once every buyer has paid, the farm will owe him':
      'Jab har buyer paisa de dega, farm us ka itna dena hoga',
  'Once every buyer has paid, he will owe the farm':
      'Jab har buyer paisa de dega, wo farm ka itna dena hoga',
  'Both figures already have the %s he owes the farm taken off — the feed, the rent, his share of the advance.':
      'Dono figures me se %s pehle hi kaat liya gaya hy jo wo farm ka dena hy — feed, kiraya, advance ka hissa.',
  'Char Yar (Rs)': 'Char Yar (Rs)',
  '%s (Rs)': '%s (Rs)',
  'Both farms together: %s — that is the total above.':
      'Dono farm mila kar: %s — yehi uper ka total hy.',
  'Leave both empty if none of this entry is %s\'s.':
      'Dono khaali chhor dein agar is entry me %s ka kuch ni hy.',
  'The two come to %s and the total says %s. The total is what the farm earned; put the halves right, or the total.':
      'Dono mila kar %s banta hy or total %s keh raha hy. Total wo hy jo farm ne kamaya; dono hisse theek karein, ya total.',
  'Entry corrected, but his account did not follow. %s':
      'Entry theek ho gayi, lekin us ka account saath ni chala. %s',
  'Buyer names to put right': 'Buyer k naam theek karne hain',
  '%s lines on his account carry the Sheet\'s name for a buyer instead of the farm\'s own. No figure changes. Until they match, the app cannot tell which of his runs a buyer has paid for, so all of his milk reads as still out with a buyer.':
      'Us ke account ki %s lines par buyer ka naam Sheet wala hy, farm ka apna nahi. Koi figure nahi badlega. Jab tak naam na milein, app ye nahi bata sakti k kis run ka paisa buyer ne diya hy — is liye us ka sara doodh "abhi buyer k pass" dikhta hy.',
  'Put %s buyer names right': '%s buyer naam theek karein',
  'Write %s and put %s names right': '%s likhein or %s naam theek karein',
  '%s lines written, %s buyer names put right.':
      '%s lines likh di gayin, %s buyer naam theek kar diye.',
};
