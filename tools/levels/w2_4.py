"""World 2, stage 4 — Tangled Lights: fairy lights that blink in turn, and grumpy knots of them that roll about."""
from climb import Climb
c = Climb("w2-4", "Tangled Lights", 30, "lights", 0.6)
c.room(14, """
0: o7-15/2 t16
3: =21-25 o22-24
6: fairy(17,w=3,period=4,group=0) o18
8: fairy(12,w=3,period=4,group=1) o13
11: =6-10 o7-9
""")
c.room(15, """
0: =4-14 #15-29~2 C17 t23 o20-26/2
3: fairy(1,w=3,period=4,group=0)
6: fairy(5,w=3,period=4,group=1)
9: fairy(9,w=3,period=4,group=0)
12: =13-18 t15 o14-17
""")
c.room(15, """
0: =11-21 #22-29~2 #0-5~2 C24 h4
3: =26-29 o27-28
6: fairy(22,w=3,period=3,group=0) o23
8: fairy(17,w=3,period=3,group=1) o18
8: fairy(26,w=3,period=3,group=1) O27
9: b14
10: =13-15
12: =9-11 o9-11
""")
c.room(16, """
0: =8-17 #18-29~2 C20 t25
2: |5*8
5: o5
8: o5
10: =7-11 t9
12: fairy(13,w=2,period=4,group=0) fairy(17,w=2,period=4,group=1)
13: o13.5 o17.5
14: =20-23 o21-22
""")
c.power("gustScarf", 4, (12, 49))
c.room(17, """
0: =17-25 #0-16~2 C8
5: fairy(27,w=2,period=6,group=0) o27.5
8: o23
10: fairy(17,w=3,period=6,group=1) o18
14: =8-12 t10 o9-11
""")
c.room(16, """
0: =6-15 #16-29~2 C18 t24
5: =0-2 o1
6: b6 o5
9: fairy(8,w=2,period=4,group=0)
9: fairy(14,w=2,period=4,group=1) o11.5
9: fairy(20,w=2,period=4,group=0) o17.5
12: =24-28 o25-27
""")
c.room(16, """
0: =21-29 #8-20~2 C18 h12
4: =4-6 o5 o7
8: fairy(9,w=3,period=4,group=1) o10
12: O0.5
11: =0-2
13: =15-19 t17 o16-18
""")
c.room(14, """
0: =8-20 #21-29~2 C24 t27
3: =4-7 o5-6
5: fairy(0,w=3,period=4,group=1)
8: fairy(4,w=3,period=4,group=0) o5
11: =9-13 f11 o10-12
""")
c.room(15, """
0: =6-16 #17-29~2 C19 n26
3: =26-29 o27-28
4: o23.5
6: fairy(21,w=3,period=3,group=0)
8: S17*6
8: o17
9: =11-13
12: =6-10 t8 o7-9
""")
c.room(16, """
0: =3-13 #14-29~2 C16 t21 t26
3: =0-2 o1
5: fairy(5,w=2,period=4,group=1)
8: fairy(10,w=2,period=4,group=0) o10.5
10: fairy(14,w=2,period=4,group=1) o14.5
13: =17-21 g19 o18-20
""")
c.room(15, """
0: =14-24 #0-13~2 C11 U9 t4
3: =26-29 o27-28
6: fairy(22,w=2,period=2,group=0)
6: fairy(18,w=2,period=2,group=1)
6: fairy(14,w=2,period=2,group=0) o18-21
7: =9-11 o10
9: =5-7
12: =9-13 t11 o10-12
""")
c.room(16, """
0: =6-16 #17-29~2 C19 h23
1: |28*7
4: o28
7: fairy(23,w=3,period=4,group=0) o24
9: fairy(18,w=3,period=4,group=1) o19
10: b15
11: =12-15
13: =7-10 o8-9
""")
c.room(15, """
0: =3-13 #14-29~2 C16 t22
3: =0-2
5: c3-6 o4-5
7: fairy(8,w=2,period=3,group=0) o8.5
9: fairy(12,w=2,period=3,group=1) o12.5
9: =16-18
12: =20-24 t22 o21-23
""")
c.room(16, """
0: =17-27 #0-16~2 C14 t5 t9
2: S13*8 =27-29
3: o13
5: =23-25 o24
7: fairy(19,w=2,period=4,group=0)
9: fairy(15,w=2,period=4,group=1) O11
9: fairy(10,w=2,period=4,group=0)
11: fairy(6,w=2,period=4,group=1)
13: =8-12 o9-11
""")
c.room(15, """
0: =5-15 #16-29~2 C18 f24
3: =27-29 o28
5: c24-26
7: fairy(22,w=2,period=3,group=0) o22.5
8: fairy(18,w=2,period=3,group=1) o18.5
10: =13-15 t14
12: =8-11 o9-10
""")
c.room(16, """
0: =4-14 #15-29~2 C17 t21 h26
3: =0-2 o1
6: fairy(4,w=2,period=3,group=0)
6: fairy(9,w=2,period=3,group=1) o7
8: fairy(14,w=2,period=3,group=0) o12.5
10: fairy(18,w=2,period=3,group=1) o17
11: =22-25 o23-24
13: =17-20 b19
""")
c.room(15, """
0: =13-24 #0-12~2 #25-29~2 C10 t5 o26-28
3: =0-2
6: =4-7 t6
8: fairy(9,w=2,period=2,group=0) o9.5
10: fairy(13,w=2,period=2,group=1) o13.5
12: =17-21 o18-20
""")
c.room(15, """
0: =14-24 #0-13~2 #25-29~2 C11 f7
2: |3*7
5: o3
7: o3
8: fairy(6,w=2,period=4,group=0)
10: fairy(10,w=2,period=4,group=1) o10.5
12: =14-18 t16 o15-17
""")
c.room(16, """
0: =12-21 #22-29~2 #0-5~2 C24 h3
3: =26-29 o27-28
5: fairy(21,w=3,period=3,group=0) o22
8: =16-18 o17
10: fairy(11,w=3,period=3,group=1) o12
13: =15-20 t18 o16-19
""")
c.finish(6, """
0: =14-24 #0-13~2 #25-29~2 C12 o8-11
""")
