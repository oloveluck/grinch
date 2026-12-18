;; The concrete syntax of grinch: one ("emoji" construct) pair per line.
;; The owner's file: change any emoji freely. Each emoji and each construct at most once.
(
 ;; numerals: the Twelve Days of Christmas (0 = nothing but snow)
 ("❄️" digit0)   ; nothing but snow
 ("🍐" digit1)   ; a partridge in a pear tree
 ("🕊️" digit2)   ; two turtle doves
 ("🐔" digit3)   ; three French hens
 ("🐦‍⬛" digit4)  ; four calling birds
 ("💍" digit5)   ; five gold rings
 ("🪿" digit6)   ; six geese a-laying
 ("🦢" digit7)   ; seven swans a-swimming
 ("🐄" digit8)   ; eight maids a-milking
 ("💃" digit9)   ; nine ladies dancing

 ;; parsing: reading the letters to Santa
 ("📜" lines)      ; Santa's list, one line per child
 ("✉️" paragraphs) ; separate letters
 ("🍬" ints)       ; pick the sweets (numbers) out of the wrapper
 ("✨" chars)      ; every little sparkle
 ("🍫" grid)       ; an advent calendar is a grid of doors
 ("🎶" words)      ; the words of a carol
 ("📮" code)       ; the post box turns letters into numbers (v2)

 ;; arithmetic and comparison
 ("🎅" add)        ; Santa brings more
 ("💚" sub)        ; the Grinch takes away
 ("🎄" mul)        ; a tree branches and multiplies
 ("🥧" div)        ; pie, sliced evenly
 ("🍗" mod)        ; the leftovers
 ("🧝" min)        ; the smallest helper
 ("🏔️" max)        ; the North Pole peak
 ("🧤" eq)         ; a matching pair of mittens
 ("🧦" ne)         ; odd socks
 ("🛷" lt)         ; sledding downhill
 ("🌠" gt)         ; a rising star
 ("🥂" match)      ; two equal glasses

 ;; lists
 ("🛍️" sum)        ; everything in one bag
 ("🎆" product)    ; it multiplies explosively
 ("🧣" length)     ; how long is the scarf
 ("🦌" reverse)    ; reindeer backing up the sleigh
 ("🧸" sort)       ; sorting the toys
 ("🧥" zip)        ; zip up your coat
 ("🏠" windows)    ; windows along a street of houses
 ("🔔" pick)       ; ring the one you want
 ("🥛" take)       ; Santa takes the milk
 ("🪵" drop)       ; a log dropped on the fire
 ("🕯️" count)      ; counting the advent candles
 ("⭐" unique)     ; only one star on top
 ("🚂" range)      ; a toy train of carriages
 ("🧶" concat)     ; knit it together
 ("🌟" find)
 ("🏘️" near)       ; the neighbours carolling door to door (v17)
 ("🎟️" in)         ; on the guest list (v17)       ; the guiding star finds where it is (v2)
 ("🧭" turn)       ; turning the sleigh (v5)
 ("🗺️" parts)      ; the map gives row and column (v5)
 ("⛪" group)      ; the congregation gathers by family (v7)
 ("🧺" box)
 ("🪞" flip)       ; the mirror on the mantel (v12)
 ("💡" graph)      ; a string of Christmas lights (v11)
 ("🪩" nodes)      ; every bauble (v11)
 ("🧵" at)         ; follow the wire; look a key up (v11, generalised v13)
 ("🧾" dict)
 ("🧩" solve)
 ("🥶" minus)
 ("🎿" spans)
 ("📯" cheapest)   ; the post horn: the postman's shortest round (v23)      ; ski runs: stretches of snow, from here to there (v22)      ; below zero (v21)      ; the last piece falls into place (v14)       ; Santa's list: names to verdicts (v13)
 ("🐾" bfs)
 ("🔗" comps)
 ("🕸️" lattice)    ; frost lace on the window: the grid as a web (v19)
 ("🤝" assign)     ; every elf paired with one job (v19)      ; the paper chain: links hold each part together (v18)        ; reindeer tracks spreading out (v11)
 ("🔢" digits)     ; counting down to Christmas (v9)
 ("🧮" undigits)   ; the elves' abacus (v9)
 ("🔁" replace)    ; re-gifting (v9)        ; a Christmas hamper holds things (v3)
 ("👼" id)
 ("🧑‍🎄" left)      ; Mx Claus, on the left (v6)         ; the angel leaves it untouched

 ;; 1-modifiers: wrapping presents
 ("🎁" each)       ; a present for everyone
 ("🎠" across)     ; the carousel takes each rider past the same view (v7)
 ("🔦" seek)       ; searching the dark for the first present (v8)
 ("🔭" bisect)      ; zooming in on the star (v16)
 ("🪄" by)         ; the wand picks the branch (v10)
 ("⏳" until)      ; waiting for Christmas morning (v15)
 ("🦶" trek)       ; the journey home: fewest steps to the goal (v20)
 ("🎀" fold)       ; tie it all into one bow
 ("📦" scan)       ; unboxing step by step
 ("🍽️" table)      ; Christmas dinner: everyone with everyone
 ("☃️" fixpoint)   ; roll the snowball until it stops growing
 ("🤶" swap)       ; Mrs Claus takes the other side
 ("🪅" spread)     ; the piñata spreads its contents
 ("😇" keep)       ; only the nice list

 ;; 2-modifiers
 ("🌨️" over)       ; snow falls over both sides
 ("🥨" also)       ; two loops tied together
 ("🍭" with)       ; a candy cane is a hook (v3)
 ("🔥" power)      ; stoke the fire n times

 ;; helper names: North Pole animals
 ("🐧" slotA) ("🐻‍❄️" slotB) ("🦭" slotC) ("🦊" slotD) ("🦉" slotE) ("🐿️" slotF)
 ("🦃" slotG) ("🐑" slotH) ("🐇" slotI) ("🦔" slotJ) ("🐈" slotK) ("🐕" slotL)
 ("🦙" slotM)
 ("🐐" slotN)
 ("🐂" slotO)
 ("🐎" slotP)
 ("🦝" slotQ)
 ("🦡" slotR)
 ("🦫" slotS)
 ("🐓" slotT)
 ("🦚" slotU)
 ("🦜" slotV)

 ;; structure
 ("🌛" open)       ; Christmas Eve moon, opening
 ("🌜" close)      ; and closing
 ("🏷️" is)         ; the gift tag names it
 ("🎋" alt)        ; a branch of the tree (v9)
 ("💌" note)       ; a note: rest of the line is ignored
)
