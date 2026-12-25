extends RefCounted
## Original vector plates. Each is rasterised once, with transparent edges.
## source size, registration point, painted paths. All pivots in local pixels.
const INK := "#221e29"
var plates: Dictionary = {}

func add(key: String, w: int, h: int, x: int, y: int, art: String, pen := 3.0) -> void:
	var svg := '<g stroke="#221e29" stroke-linecap="round" stroke-linejoin="round" stroke-width="%s">%s</g>' % [pen, art]
	if key in ["barlow","grumble","pack","container","bag","gbody","bbody","tyre"]:
		var dots := '<g stroke="none" fill="#241525" opacity=".29">'
		var pitch := 6 if key!="container" else 9
		for row in 5:
			for col in 9-row:
				var px := w*0.24+(col+0.5*(row%2))*pitch
				var py := h*(0.31 if key=="barlow" else 0.50)+row*pitch*0.79
				dots += '<circle cx="%s" cy="%s" r="%s"/>' % [px,py,1.8-row*0.28]
		svg += dots+"</g>"
	var pic := Image.new()
	var src := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [w,h,svg]
	var error := pic.load_svg_from_string(src, 2.0 if w < 400 else 1.0)
	assert(error == OK, key)
	pic.generate_mipmaps()
	plates[key] = [Vector2(w,h),Vector2(x,y),ImageTexture.create_from_image(pic),svg]

func _init() -> void:
	_harbour()
	_people()
	_props()
	_details()

func _details() -> void:
	add("flare",232,205,116,103,"""
<path d="M5 108L72 83L42 25L104 59L134 5L148 64L212 29L178 89L228 112L171 131L205 193L138 154L102 199L92 153L19 176L55 126Z" fill="#ff5820" stroke-width="7"/>
<path d="M28 107L93 92L73 56L113 81L130 37L137 85L185 63L159 103L201 114L142 123L173 160L124 139L107 173L96 132L52 151L77 116Z" fill="#ffcb17" stroke="none"/>
<path d="M65 104L111 94L130 67L129 103L163 110L124 118L111 145L103 116Z" fill="#fffde4" stroke="none"/>""")
	add("smoulder",167,113,84,92,"""<path d="M14 93Q-3 69 27 56Q15 15 54 24Q85 -9 108 22Q145 15 138 52Q176 66 151 93Q115 111 80 96Q48 112 14 93Z" fill="#56506a" fill-opacity=".52" stroke="none"/>
<path d="M27 66Q25 50 40 44Q33 25 61 33Q87 3 108 33Q137 26 132 57Q115 43 100 53Q80 30 61 57Q43 50 27 66Z" fill="#fff2d2" fill-opacity=".66" stroke="none"/>""")
	add("speech",52,26,26,13,'<path d="M2 9Q22 4 50 7Q36 30 16 21Z" fill="#4b2026"/><path d="M7 8L46 7L39 12L15 12Z" fill="#fff2d1" stroke="none"/><path d="M17 19Q26 14 33 20" fill="#f26d64" stroke="none"/>',2.5)
	add("lid",62,26,31,13,'<path d="M3 11Q29 -1 59 12Q30 32 3 11Z" fill="#dc914e" stroke="none"/><path d="M3 11Q30 22 58 11" fill="none"/>',3.8)
	add("shock",77,59,38,53,'<path d="M7 14L28 39L19 6ZM43 31L57 7L45 3ZM54 44L72 34L69 22Z" fill="#ffdd37"/>',3)
	add("wave",157,53,78,26,'<ellipse cx="78" cy="26" rx="72" ry="20" fill="none" stroke="#fff3cc" stroke-width="5" stroke-dasharray="48 9"/>',1)
	add("drum",92,81,45,10,"""
<path d="M11 4H77L87 25V62L72 77H16L4 66V21Z" fill="#53492f"/>
<path d="M14 15H72V67H14Z" fill="#907031"/>
<path d="M18 23H68M18 59H68M80 29V52" stroke="#d4ac5f" fill="none"/>
<path d="M6 8H74L79 29H11Z" fill="#332323"/>
<path d="M16 10L20 26M27 10L31 26M38 10L42 26M49 10L53 26M60 10L64 26" stroke="#ffd047" stroke-width="6"/>
<path d="M25 37H60V54H25Z" fill="#4a392a"/>
<path d="M30 42H56M30 48H56" stroke="#d9ad5b"/>""",3)
	add("cooler",92,40,6,20,"""
<path d="M3 8H84V32H3Z" fill="#4a4840"/>
<path d="M4 12H80" stroke="#c6b584"/>
<path d="M12 5H22V35H12ZM75 3H87V37H75Z" fill="#867246"/>
<path d="M29 19H65" stroke-dasharray="3 8" stroke-width="9"/>""",3)
	add("long_barrel",119,28,5,14,"""
<path d="M3 7H105V21H3Z" fill="#5b584a"/>
<path d="M7 10H101" stroke="#dbd4b3"/>
<path d="M77 3H115V25H77Z" fill="#39394a"/>
<path d="M81 8H110" stroke="#948f7a"/>
<path d="M85 13V20M95 13V20M105 13V20"/>""",3)
	add("optic",153,66,72,60,"""
<path d="M46 34H57V60H46ZM89 34H100V60H89Z" fill="#696050"/>
<path d="M18 14H121V39H18Z" fill="#605644"/>
<path d="M32 20H117" stroke="#c7b37b"/>
<path d="M5 7H30V46H5ZM105 14L125 4H146V50H125L105 39ZM62 5H81V18H62Z" fill="#3f3a36"/>
<path d="M14 11V42M23 11V42M126 9V45" stroke="#9d864c"/>
<ellipse cx="143" cy="27" rx="6" ry="21" fill="#23c4de"/>
<path d="M142 16L143 25" stroke="white"/>""",3)
	add("brass",41,17,20,8,'<path fill="#cf771b" d="M3 2H38V15H3Z"/><path stroke="#fff49c" d="M8 5H34"/><path d="M8 2V15M36 5V11"/>',2.2)
	add("chip",54,29,26,15,'<path fill="#a85e36" d="M3 21L13 5L34 3L51 17L39 25L16 24Z"/><path fill="#ffe18b" d="M3 21L13 5L34 3L26 12Z"/>',2.4)
	add("dust",208,140,104,78,'<path fill="#e29754" fill-opacity=".80" d="M21 117Q-15 98 24 73Q18 40 64 44Q87 0 132 37Q166 22 177 68Q225 92 183 117Z"/><path stroke="none" fill="#ffe3a0" d="M11 98Q3 75 28 76Q26 39 69 48Q90 8 131 41Q169 29 174 71Q211 82 194 103Q179 82 153 86Q142 60 102 72Q85 59 64 86Q36 81 11 98Z"/>',2)
	add("mo_eye",53,26,26,13,'<path d="M4 16Q21 9 46 6Q36 28 4 16Z" fill="#fff5dd"/><ellipse cx="34" cy="12" rx="6" ry="6"/><circle cx="36" cy="10" r="2" stroke="none" fill="white"/><path d="M3 15L49 5" stroke-width="4"/>',2.4)
	add("mo_wrap",174,89,87,36,"""
<path d="M4 12Q44 8 126 41L168 29L158 69L126 85Q74 54 15 54Z" fill="#c38131"/>
<path fill="#f7bd50" d="M5 8Q69 14 120 37Q143 44 168 25L150 57L128 65Q73 36 15 39Z"/>
<path d="M21 14L33 33L54 19L73 42L93 32L111 57L133 46L148 51L160 36M17 26L32 16L50 37L68 25L88 49L106 38L121 60L146 43" stroke-width="5" stroke="#44372b" fill="none"/>
<path d="M26 48Q84 46 126 76L147 65" fill="none"/>""",3)
	add("captain",148,91,74,46,"""
<path fill="#203529" d="M6 8L84 37L131 57L112 82L38 59Z"/>
<path fill="#ffedbc" d="M49 16L112 42L135 67L86 54Z"/>
<path fill="#556121" d="M7 7L56 21L92 60L61 48L51 62L20 38Z"/>
<path fill="#c58423" d="M9 43Q25 33 64 52L71 66L53 74L12 60Z"/>
<path d="M13 48L56 61M21 55L20 65M31 58L29 69M41 62L39 73" stroke="#ffe576" stroke-width="5"/>""",3.5)
	add("lens_glint",65,66,32,33,'<path fill="#fff9da" d="M31 0L36 26L64 31L38 36L32 65L27 37L1 32L26 27Z"/>',0)

func _harbour() -> void:
	add("cumulus",624,246,310,235,"""
<path fill="#fffaed" d="M0 224Q18 206 45 208Q46 183 82 191Q89 166 111 165Q98 130 134 128Q143 88 187 100Q202 77 229 86Q235 35 281 49Q301 2 345 17Q392 -4 408 45Q447 43 439 87Q466 72 488 105Q515 94 533 129Q576 130 569 167Q591 160 603 192L623 219Z"/>
<path fill="#c5e7ff" d="M30 223L96 190L142 188Q112 163 172 151Q170 129 203 132Q214 114 252 122Q232 94 280 91Q294 52 314 65Q336 35 354 51L370 69L360 55Q390 51 392 87Q421 84 416 118Q431 109 446 123Q472 103 492 150Q520 133 532 172Q578 162 570 187L601 203L618 218Z"/>
<path fill="#fff7e6" d="M114 183Q151 157 172 178Q178 146 228 146Q240 122 271 140Q268 109 308 107Q306 79 348 88Q314 83 340 63Q351 81 368 82L360 99Q395 90 407 127Q427 148 458 147Q503 151 493 182L427 177L349 134L261 156L216 166L182 197Z"/>
<path fill="#9bcdf5" d="M6 224L143 206L201 215L254 175Q282 165 289 185Q298 154 332 170Q340 137 379 158L409 178Q439 171 456 190Q498 172 529 203L616 218L445 232L350 227L158 236Z"/>
<path fill="#fffeee" d="M90 238L242 231L328 234ZM400 222L552 213L593 221Z"/>""",0)
	add("cloud",460,120,230,105, """
<path fill="#eafffa" d="M2 101Q27 85 72 84Q75 55 114 62Q132 26 163 45Q183 6 224 8Q278 4 292 54Q331 37 351 71Q396 62 400 84L457 101Z"/>
<path fill="#addfea" d="M3 102L91 90L71 83L154 85Q132 62 181 68Q202 30 253 47L231 51Q257 57 257 79L300 72L288 89L362 86L453 101Z"/>
<path fill="#fffbed" d="M108 111L360 107L300 116Z"/>""",0)
	add("island",660,220,330,220, """
<path fill="#80bcbc" d="M0 164L90 122L114 127L186 75L212 86L250 50L347 115L380 111L407 139L494 88L552 118L660 148V220H0Z"/>
<path fill="#478795" d="M0 181L95 148L127 156L208 106L267 146L328 124L352 160L480 128L555 158L660 168V220H0Z"/>
<path fill="#285872" d="M0 190H58V168H106V186H160V149H194V164H246V189H400V171H437V134H455V175H484V164H540V191H660V220H0Z"/>
<path d="M34 175V94H48V166M344 183V104H364V182M382 178V98H392V177" fill="#45738a"/>
<path d="M38 104H47M345 117H362M382 110H392" stroke="#fac088" stroke-width="8"/>""",0)
	add("ship",430,160,215,151, """
<path d="M42 108V53H69V19H91V84H336V39H344V98" fill="#ed7250"/>
<path d="M27 89V46H18V38H115V48H103V95" fill="#fff2cd"/>
<path d="M33 54H95M36 73H72" stroke="#31536a" stroke-width="10" stroke-dasharray="11 5"/>
<path d="M119 95V65H182V36H239V92" fill="#c54534"/>
<path d="M184 92V63H315V92" fill="#488599"/>
<path d="M7 86L321 95L330 77L424 66L380 141H37Z" fill="#264056"/>
<path d="M24 120H394L380 145H36Z" fill="#da5836"/>
<path d="M340 91L399 82M303 107H63" stroke="#ffe2a1" stroke-width="5"/>
<path d="M6 147H418L320 157Z" fill="#d9fff6" stroke="none"/>""")
	add("crane",620,490,477,486, """
<path d="M300 118L397 11L595 162M45 66L397 11L466 201M395 11L468 50" fill="none" stroke-width="5"/>
<path d="M346 484L421 172H490L590 484H537L460 267L399 484Z" fill="#e28b23" stroke-width="7"/>
<path d="M405 225L383 324L407 309L433 225M482 227L542 434L558 437L507 261" fill="#ffcf44" stroke="none"/>
<path d="M406 406H531L423 315H502L451 249L436 308M392 353L352 475M532 320L575 475" fill="none" stroke-width="10"/>
<path d="M337 451H412V484H329ZM529 451H603L615 484H536ZM363 229V208H594V229Z" fill="#394552"/>
<path d="M32 41L517 156L495 196L11 73Z" fill="#fcbf2c" stroke-width="6"/>
<path d="M34 76L70 54L91 92L124 66L145 104L184 81L207 120L243 95L268 135L306 111L327 151L367 126L391 166L426 143" fill="none" stroke-width="6"/>
<path d="M28 47L416 140" stroke="#ffeda3" stroke-width="5"/>
<path d="M372 203V146L388 120H474V207Z" fill="#ffcb42" stroke-width="6"/>
<path d="M380 170L396 131H428V171ZM439 131H464V170H439Z" fill="#31556c"/>
<path d="M392 160L415 135M447 157L459 141" stroke="#95d8df" stroke-width="5"/>
<path d="M475 156H607V209H475Z" fill="#ea8c24" stroke-width="6"/>
<path d="M482 166H598M390 185H421" stroke="#ffdf5e" stroke-width="8"/>
<path d="M500 186H582" stroke-width="15" stroke-dasharray="8 5"/>
<path d="M25 67L55 198L58 67M55 198V223L29 259M55 223L153 246" fill="none"/>
<g transform="rotate(-9 92 268)">
<path d="M9 297V259L48 249L77 223H135L156 251L192 265L188 293Z" fill="#ed5535" stroke-width="6"/>
<path d="M61 249L82 230H105V249ZM115 230H131L145 249H115Z" fill="#7ac5d5"/>
<path d="M18 265H166" stroke="#ffb449" stroke-width="6"/>
<circle cx="47" cy="293" r="18" fill="#243347"/><circle cx="152" cy="293" r="18" fill="#243347"/>
<path d="M46 293H48M151 293H153" stroke="#aca9a5" stroke-width="15"/></g>""",4)
	add("container",324,143,162,143, """
<path d="M4 22L54 3H319V116L280 139H4Z" fill="#853d33"/>
<path d="M4 22H280V138H4Z" fill="#c85535"/>
<path d="M6 23L55 4H317L280 23Z" fill="#ffb15c"/>
<path d="M18 34H268M18 125H268" stroke="#ff9960" stroke-width="6"/>
<path d="M26 39H268" stroke-width="11" stroke-dasharray="2 16"/>
<path d="M20 84H267" stroke="#8b392a" stroke-width="75" stroke-dasharray="6 12" stroke-linecap="butt"/>
<path d="M290 24V118M310 15V109" stroke="#351f2b" stroke-width="6"/>
<path d="M179 30L203 30L188 36L190 39L144 47L169 37ZM95 112L241 93L220 101L131 111L85 121Z" fill="#79332b" stroke="none"/>
<path d="M220 111H267L261 126H214Z" fill="#e7ce8b" stroke-width="2"/>
<path d="M225 115H253M221 121H249" stroke-width="2"/>
<path d="M38 57H108L79 78H61L83 95H50L27 76H51Z" fill="#ffdf9a" stroke="none"/>""",5)
	add("tyre",140,80,70,78, """
<path d="M6 26Q5 6 68 3Q133 4 135 25L131 54Q124 77 64 76Q10 74 6 53Z" fill="#282938"/>
<ellipse cx="70" cy="26" rx="64" ry="23" fill="#565465"/>
<ellipse cx="70" cy="25" rx="39" ry="12" fill="#211f2b"/>
<path d="M15 47L19 60M31 51L37 67M54 55L58 69M76 55L79 69M100 53L103 66M119 48L120 58" stroke="#494553" stroke-width="7"/>
<path d="M10 22Q21 4 79 7" fill="none" stroke="#ffcf86" stroke-width="4"/>""",4)

func _people() -> void:
	# Individual commander silhouettes for the existing selection menu.
	add("marsh",224,196,112,98, """
<path d="M94 37Q56 4 32 31Q18 25 12 47Q-2 56 15 80Q3 102 21 116Q17 139 44 144Q73 161 89 127Z" fill="#362332"/>
<path d="M10 58Q22 36 47 40M26 81Q37 58 56 68M37 119Q50 103 67 108" stroke="#794433" fill="none"/>
<path d="M72 54L173 47L178 99L201 120L182 124L181 160L144 183L83 143L65 112Z" fill="#a35a3f"/>
<path d="M136 84L169 77L174 106L190 118L164 120L170 142L131 131Z" fill="#d98a5b" stroke="none"/>
<path d="M142 100L176 97Q161 128 142 100" fill="#fff3cb"/>
<path d="M164 101V108M147 89Q166 75 178 84M152 140L177 136" fill="none" stroke-width="7"/>
<path d="M59 69L92 45L131 64L111 124L100 157L67 141Z" fill="#352434"/>
<path d="M100 119Q68 94 73 123Q78 143 98 137" fill="#c3714c"/>
<circle cx="88" cy="137" r="9" fill="#ffcc37"/>
<path d="M41 77L28 34L119 7L192 22L173 57L218 71L158 83L67 87Z" fill="#586b32"/>
<path d="M46 72L178 45L172 61L211 72L150 79L54 85Z" fill="#26322a"/>
<path d="M41 57L152 37M181 65L205 71" stroke="#ffd453" stroke-width="6"/>
<path d="M133 22L157 19L164 41L151 57L129 44Z" fill="#f4b72d"/>""",5)
	add("whitlock",232,200,113,99, """
<path d="M25 93L7 58L33 65L24 26L52 47L59 9L84 38L115 13L137 48L172 32L148 117L106 174L70 147L51 172L42 135L15 144L35 113L8 105Z" fill="#f2d8ad"/>
<path d="M81 68L178 62L184 111L222 129L186 136L164 176L107 170L79 119Z" fill="#efa567"/>
<path d="M172 137L213 149L177 159L187 185L156 165L126 187L131 157Z" fill="#fff4cd"/>
<path d="M36 81L155 95" stroke="#513c2e" stroke-width="22"/>
<circle cx="185" cy="87" r="30" fill="#92cfe3" stroke-width="10"/>
<circle cx="136" cy="94" r="38" fill="#c4f2ee" stroke-width="12"/>
<circle cx="149" cy="95" r="9"/><circle cx="197" cy="86" r="6"/>
<path d="M112 91L131 71M116 104L137 81M178 86L189 70" stroke="#fff" stroke-width="6"/>
<path d="M52 65Q98 4 156 47L161 55L100 61Z" fill="#748139"/>""",5)
	add("mo",225,207,107,104, """
<path d="M40 40Q85 -4 166 27L193 75L191 105L211 126L201 161L153 194L55 172L23 94Z" fill="#613328"/>
<path d="M114 61L170 55L186 110L204 121L185 134L143 117Z" fill="#a6633b" stroke="none"/>
<path d="M73 25L117 106L191 78L176 52L117 85L91 17" fill="#281d25"/>
<path d="M132 87L174 74L179 109Q148 136 132 87" fill="#211c24"/>
<path d="M57 113L121 136L173 120L203 132L211 173L164 201L81 182L46 160Z" fill="#26202b"/>
<path d="M144 149L188 144L178 160L147 158Z" fill="#fff1ba"/>
<path d="M8 117L24 54L76 15L127 16L180 29L191 60L93 49L45 71L64 123L13 162L23 118Z" fill="#697433"/>
<path d="M40 49L80 29L171 42M39 85L27 111" stroke="#c9c962" fill="none"/>
<circle cx="72" cy="111" r="19" fill="#955733"/><circle cx="69" cy="128" r="9" fill="#ffca52"/>""",6)
	add("pip",230,196,115,98, """
<path d="M54 80L185 77L169 165L131 189L83 176L65 131Z" fill="#ffb57c"/>
<ellipse cx="93" cy="127" rx="19" ry="23" fill="#fff5d9"/><ellipse cx="130" cy="125" rx="19" ry="23" fill="#fff5d9"/>
<path d="M92 128H93M122 125H123" stroke-width="10"/>
<ellipse cx="110" cy="161" rx="16" ry="12" fill="#81362c"/>
<path d="M55 95L48 142L71 124L81 98L97 115L127 90L152 118L176 104L176 147L194 112L179 68Z" fill="#ffcd44"/>
<path d="M20 72Q36 -8 141 12Q211 22 201 103L225 132L6 90Z" fill="#2956a2"/>
<path d="M35 66Q55 5 152 23L86 35L59 75Z" fill="#6d9ae1" stroke="none"/>
<path d="M15 78L205 119" stroke="#ffc839" stroke-width="8"/>
<path d="M86 42L122 47L107 68Z" fill="#ffeb92"/>""",6)
	add("vex",206,206,101,103, """
<path d="M29 67Q76 -19 174 48L199 158L164 197L88 162L31 191L8 148Z" fill="#c1c8d8"/>
<path d="M48 63L157 79L143 147L86 179L47 146Z" fill="#efae7a"/>
<path d="M45 103L73 110L50 114M94 109L133 94Q126 127 94 109" fill="#fff7ce"/>
<path d="M112 105L111 111M69 139Q86 152 106 136" stroke-width="7" fill="none"/>
<path d="M134 60L101 109L139 86L123 124L152 104L147 183L185 157L182 80Z" fill="#f3eee2"/>
<path d="M17 69L85 10L184 25L172 71L114 80L27 91L5 83Z" fill="#27487d"/>
<path d="M16 71L170 51L163 70L13 85Z" fill="#19233d"/>
<path d="M29 67L166 47" stroke="#ffce4b" stroke-width="7"/>
<path d="M63 30L97 24L94 52L78 61L63 52Z" fill="#ffc22c"/>""",5)
	add("barlow",222,184,104,91, """
<path d="M49 81Q30 108 37 134L51 127L49 147L83 137L82 161L147 151L158 100Z" fill="#a84821" stroke-width="6"/>
<path d="M103 67L184 76L186 106Q212 113 209 126Q206 134 187 132Q192 164 165 170L116 159L90 120Z" fill="#ec9051"/>
<path d="M141 102L178 95L183 111L202 117L191 123L177 119L169 139L147 132Z" fill="#ffbf78" stroke="none"/>
<path d="M158 106L182 101Q178 127 165 119Z" fill="#fff4d9"/>
<path d="M177 107V113" stroke-width="7"/>
<path d="M173 127Q154 124 146 144L159 141L156 152Q183 149 188 135Q199 148 213 139Q202 121 187 126Z" fill="#b44315"/>
<path d="M166 132L155 141M179 132L169 143" stroke="#ff862f" stroke-width="3"/>
<path d="M113 110Q92 88 84 111Q84 135 118 140L131 132" fill="#ffb071"/>
<path d="M96 117Q99 107 111 120" fill="none"/>
<path d="M47 114L46 126L57 119L54 135L67 130L70 142L83 130L71 113" fill="#d85823" stroke-width="2"/>
<path d="M123 91Q113 122 138 157L155 160L138 130L146 93Z" fill="#563828"/>
<path d="M43 70Q14 48 8 71Q2 94 35 96M160 44Q182 22 194 37Q204 53 185 62" fill="none" stroke-width="13"/>
<path d="M44 70Q15 50 10 72Q6 90 33 93M162 44Q185 23 194 41" fill="none" stroke="#928564" stroke-width="5"/>
<path d="M27 101L29 51Q26 26 54 21L141 7Q166 6 175 31L187 71Q215 73 211 84Q186 110 37 116Q4 110 27 101Z" fill="#746958" stroke-width="7"/>
<path d="M34 89L34 44Q34 27 58 25L142 12L165 26L105 31L93 47L57 55L63 89Z" fill="#bfab83" stroke="none"/>
<path d="M76 95L128 79L116 73L164 58L164 24L184 74L145 92L49 107Z" fill="#453e3a" stroke="none"/>
<path d="M41 42L57 32L133 17M23 104Q75 104 156 85" fill="none" stroke="#ffe1a1" stroke-width="5"/>
<path d="M90 26Q126 21 150 14L141 22L161 23L153 28L106 34Z" fill="#e0c192" stroke="none"/>
<path d="M34 65L53 49L47 59L58 56L37 83ZM113 40L149 32L126 42Z" fill="#524942" stroke="none"/>
<path d="M73 42L62 54M85 41L71 59M153 42L163 53M135 69L143 65M43 68L53 66M141 75L148 70" stroke-width="2"/>
<circle cx="59" cy="79" r="7" fill="#514639"/><circle cx="57" cy="76" r="2" fill="#fff4bd" stroke="none"/>
<path d="M92 62L110 57L103 69L115 67L97 86L101 73L90 76Z" fill="#f3c74c"/>""",4)
	add("grumble",200,190,100,93, """
<path d="M32 65L157 60L169 137L144 171L76 184L39 151L31 119Q6 126 9 97L28 96Z" fill="#c86f42" stroke-width="6"/>
<path d="M40 84L142 75L147 110L130 134L132 161L77 174L53 140Z" fill="#f6a968" stroke="none"/>
<path d="M41 91L82 106Q50 130 41 91ZM98 104L146 89Q133 124 98 104Z" fill="#fff5cf"/>
<path d="M64 103H65M114 102H115" stroke-width="10"/>
<path d="M35 84L82 99M99 98L149 80" stroke-width="12"/>
<path d="M81 106L68 127L102 124" fill="#e58553"/>
<path d="M58 149Q80 133 114 145M72 158L99 155M33 125L50 130M131 120L145 115" fill="none"/>
<path d="M147 78L171 73L160 119L149 115Z" fill="#77747a"/>
<path d="M24 71L6 33Q86 -4 176 9L195 39L160 73Z" fill="#255bb0" stroke-width="7"/>
<path d="M13 36Q80 4 172 15L144 32L103 25L30 48Z" fill="#659bf4" stroke="none"/>
<path d="M26 59L171 42L158 71Q45 96 17 80L34 66Z" fill="#15243e"/>
<path d="M28 63L164 47" stroke="#ffc739" stroke-width="7"/>
<path d="M78 23L101 32L98 53L82 64L64 50L62 31Z" fill="#ffbc2d"/>
<path d="M73 38L82 45L93 36" fill="none" stroke-width="6"/>""",5)
	add("cap",180,158,90,79, """
<path d="M32 67H147V122L124 148H67L37 116Z" fill="#ce7f50"/>
<path d="M48 91L73 99M112 97L136 88M83 126L101 123" stroke-width="7"/>
<path d="M18 73Q17 9 84 6Q157 2 163 69L176 81L135 86L5 82Z" fill="#32589c"/>
<path d="M27 60Q35 12 92 14L65 26L51 51Z" fill="#91b7fe" stroke="none"/>
<path d="M70 40H112L91 63Z" fill="#ffe654"/>""",6)
	add("tin",176,148,88,74, """
<path d="M37 76H140L143 124L85 144L32 118Z" fill="#70432d"/>
<path d="M26 80Q5 8 87 8Q156 7 154 75L171 88L157 101H22L5 88Z" fill="#637a38"/>
<path d="M33 65Q33 14 111 17L63 35L54 63Z" fill="#b2bd5b" stroke="none"/>
<path d="M15 83H154" stroke="#dfb441" stroke-width="8"/>""",6)
	for green in [true,false]:
		var prefix := "g" if green else "b"
		var fabric := "#79833c" if green else "#365ead"
		var shadow := "#39442b" if green else "#1c3059"
		add(prefix+"body",196,178,98,90, ("""
<path d="M31 24Q91 -6 162 23L188 126L161 165L46 170L7 146Z" fill="FAB" stroke-width="7"/>
<path d="M29 47L54 42L47 91L93 136L157 106L165 42L186 137L159 161L38 165L12 137Z" fill="SHA" stroke="none"/>
<path d="M27 138L174 130L173 153L34 164Z" fill="#63432b"/>
<path d="M85 140H120V160H85Z" fill="#ffbd37"/>
<path d="M42 29L148 119M139 23L52 125" stroke="#443026" stroke-width="20"/>
<path d="M42 29L148 119M139 23L52 125" stroke="#b07636" stroke-width="10"/>
<path d="M11 38L60 16L71 36L23 57ZM125 24L162 12L183 40L139 50Z" fill="#f2b536"/>
<path d="M120 57H163V75H120Z" fill="#bd4136"/>
<path d="M128 59V71M151 59V71" stroke="#fff3c4" stroke-width="7"/>
<circle cx="132" cy="87" r="11" fill="#eda825"/><circle cx="154" cy="85" r="9" fill="#d2c1a1"/>""").replace("FAB",fabric).replace("SHA",shadow),4)
		add(prefix+"leg",100,158,47,12, ("""
<path d="M15 9L80 6L92 57L74 106L20 113L8 63L24 48Z" fill="FAB"/>
<path d="M15 15L34 42L21 56L65 69L39 80L76 84L72 106L27 105L11 63L25 46Z" fill="SHA" stroke="none"/>
<path d="M11 94L74 89L76 118Q99 126 94 146L14 152Z" fill="#573c2d"/>
<path d="M18 140L91 137M30 107L61 102M34 119L60 113" stroke="#bd8845" stroke-width="6"/>""").replace("FAB",fabric).replace("SHA",shadow),6)
		add(prefix+"arm",145,85,30,37, ("""
<path d="M7 30Q33 -10 66 25L100 34L87 78L26 74Q0 64 7 30Z" fill="FAB"/>
<path d="M11 40L47 58L84 43L83 74L25 72Z" fill="SHA" stroke="none"/>
<path d="M22 22L35 34L52 22M22 36L35 48L52 36" fill="none" stroke="#ffd254" stroke-width="6"/>
<path d="M80 30L109 11L122 20L139 17L139 57L110 69L80 62Z" fill="#71482b"/>
<path d="M110 33L136 28M112 45L137 40" stroke="#c58644" stroke-width="5"/>""").replace("FAB",fabric).replace("SHA",shadow),5)
	add("pack",164,167,82,83, """
<path d="M32 12Q89 -2 138 18L159 113L141 153L28 161L8 143L5 54Z" fill="#75512f" stroke-width="7"/>
<path d="M15 60Q8 15 36 14L124 12L147 51L111 77L47 82Z" fill="#b37c3a"/>
<path d="M27 64L40 131L133 122M27 29L115 21" stroke="#ecb361" stroke-width="7" fill="none"/>
<path d="M37 13L49 148M108 11L125 143" stroke="#39291e" stroke-width="16"/>
<path d="M36 13L47 142M109 14L125 140" stroke="#936638" stroke-width="9"/>
<path d="M32 71H55V91H32ZM104 64H129V84H104Z" fill="#efba41"/>
<path d="M66 66Q67 50 86 54Q96 46 107 60Q98 70 114 75Q124 92 108 106L78 111Q55 98 66 66Z" fill="#ffbd4e"/>
<path d="M76 78H77M89 65H90M98 89H99M77 96H78M88 83H89" stroke="#924618" stroke-width="6"/>""",4)
	add("scarf",223,81,174,22, """
<path d="M212 9L216 38L162 59L113 39L61 44L8 74L21 44L5 30L55 17L111 24L151 8Z" fill="#ffbf17"/>
<path d="M16 33L58 24L101 29L47 30L22 44Z" fill="#fff892" stroke="none"/>
<path d="M41 47L106 32L157 50L206 30" fill="none" stroke="#bb5a16" stroke-width="6"/>""",5)

func _props() -> void:
	add("glove",64,52,32,26,'<path d="M5 14Q7 2 17 7L21 11Q27 1 35 7L42 11Q52 3 57 13L60 33L46 47L14 46Z" fill="#764731"/><path d="M19 13L24 29M36 11L40 28M52 15L53 25" stroke="#e5aa57"/>',5)
	add("neck",121,101,60,51,'<path d="M13 4H99L114 84L15 93Z" fill="#9d5736"/><path d="M22 44L77 77L99 37" stroke="#65361f" stroke-width="10" fill="none"/>',6)
	add("blink",38,28,19,14,'<path d="M3 7L30 3L31 21L9 24Z" fill="#f7b267" stroke="none"/><path d="M4 15L31 11" stroke-width="5"/>')
	add("focus",60,42,30,21,'<path d="M4 6L30 14L56 6L30 36Z" fill="#408aff" stroke="#162039" stroke-width="5"/><path d="M14 11L30 17L46 11" stroke="#c9f7ff" fill="none"/>')
	add("ripple",238,51,119,25,'<path d="M5 13L75 9L139 13L59 16ZM91 34L172 31L225 34L164 36ZM14 42L69 40L49 44ZM134 21L195 18L170 22Z" fill="#75bac2"/><path d="M23 25H84L40 28ZM155 4H217L200 7Z" fill="#d4f1e7"/>',0)
	add("dust",390,195,195,0,'<path d="M1 9L97 4L72 15L186 11L195 15L379 5L341 21L292 20L264 32L220 27L121 50L143 37L38 45L84 25Z M58 66L191 50L79 70L97 72L9 83ZM185 96L276 75L234 91L304 90L257 98Z M174 164L334 137L259 164L193 170Z" fill="#be7950" opacity=".34"/><path d="M69 30L157 23L122 33ZM245 68L363 31L346 44L270 62ZM57 144L170 105L143 121Z" fill="#ffe19a"/>',0)
	add("bag",220,82,110,41, """
<path d="M9 64L16 43L8 19Q33 0 110 8Q180 0 209 12L203 34L215 58Q201 78 139 73Q60 84 9 64Z" fill="#b58646" stroke-width="6"/>
<path d="M13 20Q67 4 134 11L198 14L174 29L130 22L77 34L41 24L29 39Z" fill="#f4cc79" stroke="none"/>
<path d="M16 59L42 46L33 59L143 58L182 44L165 58L207 46L211 57L187 67L64 72Z" fill="#815435" stroke="none"/>
<path d="M24 19L57 15M65 15L107 14" stroke="#fff1ae" stroke-width="5"/>
<path d="M19 39L44 41M201 32L171 40M26 59L56 50M105 64L148 62M63 40L67 34M69 44L74 37M77 45L81 39M130 34L137 27" stroke="#573725" stroke-width="2"/>""")
	add("shield",148,188,74,93, """
<path d="M6 16L74 4L140 16V147L75 182L6 149Z" fill="#45505b"/>
<path d="M15 27L73 16L129 26V139L75 168L16 139Z" fill="#667685"/>
<path d="M28 41H119V66H28Z" fill="#151e31"/>
<path d="M20 88L73 116L129 88M20 112L73 141L129 112" fill="none" stroke="#ffce3d" stroke-width="11"/>""",6)
	for key in ["raptor","rhino","eagle"]:
		var tip := 225 if key == "rhino" else (293 if key == "eagle" else 257)
		var detail := '<path d="M70 39V18H135V39" fill="#484254"/>'
		if key == "eagle":
			detail = '<path d="M43 8H145V31H43ZM103 5H115V41H103Z" fill="#2e3442"/><path d="M140 9V29" stroke="#81c9cb" stroke-width="8"/>'
		if key == "rhino":
			detail += '<path d="M78 67H154V110H78Z" fill="#896c32"/><path d="M86 81H151" stroke="#edb23b" stroke-width="13" stroke-dasharray="3 7"/>'
		add(key,tip+4,118,68,58, """
<path d="M110 45H%dV59H110Z" fill="#565667"/>
<path d="M5 34L80 43L65 66L12 87Z" fill="#875339"/>
<path d="M47 35H185V67H136L119 78H71L53 95L37 85L54 61Z" fill="#393e4b"/>
<path d="M53 43H177M117 54H171" stroke="#94949b" stroke-width="5"/>
<path d="M62 54H99M124 57H174" stroke-width="9" stroke-dasharray="3 7"/>
<path d="M163 37V20L180 37M%d 39H%dV65H%dZ" fill="#333847"/>""" % [tip,tip-22,tip,tip-22]+detail,5)
	add("mag",56,65,26,5,'<path d="M7 4H44L51 54L17 61Z" fill="#36343a"/><path d="M16 10L24 49M28 8L36 47" stroke="#767378"/>',5)
	add("spark",128,112,18,56,'<path d="M7 55L61 5L50 44L124 50L67 65L95 104L39 74L24 100Z" fill="#ff8a1c"/><path d="M13 55L84 52L28 66Z" fill="#fffcd4" stroke="none"/>')
	add("shade",200,42,100,21,'<ellipse cx="100" cy="21" rx="98" ry="20" fill="#462637" fill-opacity=".36"/>',0)
	add("lane",170,68,85,34,'<path d="M4 58L85 6L166 58L86 36Z" fill="#dcff64"/>',5)
	add("dirt",140,40,70,20,'<path d="M3 20L56 15L38 5L99 17L84 26L135 30L59 35Z" fill="#ab7049"/><path d="M61 13L80 9L94 17Z" fill="#ffe391"/>',0)
	add("sky",20,200,0,200,'<defs><linearGradient id="air" x2="0" y2="1"><stop stop-color="#0064d8"/><stop offset="1" stop-color="#9de7ff"/></linearGradient></defs><path fill="url(#air)" d="M0 0H20V200H0Z"/>',0)
	add("sea",20,20,0,0,'<path d="M0 0H20V20H0Z" fill="#079aba"/><path d="M0 4H20V6H0Z" fill="#8bece4"/>',0)
	add("ground",20,200,0,0,'<defs><linearGradient id="soil" x2="0" y2="1"><stop stop-color="#f5cc8a"/><stop offset="1" stop-color="#be7650"/></linearGradient></defs><path fill="url(#soil)" d="M0 0H20V200H0Z"/>',0)
	for key in ["green","blue","tracer","hot"]:
		var colour: String = {"green":"#91c447","blue":"#429bf2","tracer":"#ffed8a","hot":"#ff7045"}[key]
		add(key,100,12,0,6,'<path d="M1 1H99V11H1Z" fill="%s"/>' % colour,0 if key in ["tracer","hot"] else 1)
