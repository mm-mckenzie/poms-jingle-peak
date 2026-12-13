"""World 2, stage 6 — The Last Branches: everything the tree has, one after another, with both of its power-ups."""
from climb import Climb
c = Climb("w2-6", "The Last Branches", 26, "crown", 1.3)
c.room(14, """
0: o7-11/2 t13
2: bauble(19,w=3,len=7,swing=2,period=4)
5: fairy(13,w=3,period=4,group=0) o14
8: =6-10 o7-9
8: candle(6,w=2,h=1)
11: =12-16 o13-15
""")
c.room(15, """
0: =7-17 #18-25~2 #0-4~2 C20 s3
0: lantern(22,w=3,dy=7,speed=4)
4: o23
8: =17-19 s18
9: fairy(12,w=3,period=4,group=1) o13
11: =6-9
12: =10-13 o11-12
""")
c.room(16, """
0: =6-16 I17-25~2 C19 q22
0: gloom(0,w=26,top=16,speed=1.5)
3: =2-5 o3-4
6: bauble(8,w=3,len=7,swing=2.5,period=3)
9: I14-17 q15
11: =18-21 o19-20
13: =12-16 o13-15
""")
c.room(15, """
0: =8-18 #0-7~2 C5
2: |2*7
5: o2
8: #5-7~1 candle(5,w=2,h=3,period=4)
9: =0-1 O0.5
12: =9-13 t11 o10-12
""", dark=True)
c.power("stickyMittens", 20, (17, 49))
c.room(17, """
0: =5-14 #15-25~2 C18
0: %25*15
2: %21*11
4: o23
7: o23
10: o23
13: =17-20 s18
14: =12-15 o13-14
""")
c.room(17, """
0: =8-17 I18-25~2 C19
2: %0*12
2: %4*9
1: =5-7
4: o2
7: o2
10: o2
11: fairy(5,w=2,period=4,group=0)
13: fairy(8,w=2,period=4,group=1) o8.5
14: =11-15 b13 o12-14
""")
c.room(15, """
0: =8-16 #17-25~2 C18
0: gloom(0,w=26,top=15,speed=1.5)
0: %25*9
2: %21*8
5: o23
10: =17-20 O18
12: =12-15 o13-14
""")
c.room(15, """
0: =8-18 #19-25~2 #0-5~2 C21 t3
3: =22-25 o23-24
5: lantern(17,w=3,dx=-9,dy=3,speed=4)
8: s13
8: =12-13
8: =4-6 o5
10: bauble(10,w=2,len=5,swing=1.5,period=3)
12: =13-17 o14-16
""")
c.power("gustScarf", 5, (19, 49))
c.room(17, """
0: =12-21 #0-11~2 C8
5: fairy(3,w=2,period=4,group=0) o3.5
9: #7-8~1 candle(7,w=2,h=3,period=4)
12: o7.5
14: =12-16 t14 o13-15
""")
c.room(17, """
0: =10-19 I0-9~2 C8 q4
4: =0-2 s1
5: bauble(22,w=2,len=9,swing=2.5,period=4) o22.5
10: fairy(16,w=2,period=4,group=1) o16.5
14: =8-12 h10 o9-11
""", dark=True)
c.room(15, """
0: =6-15 #16-25~2 C18 f23
4: lantern(21,w=3,dy=5,speed=4)
7: b18
10: =14-17 O15
12: =7-11 o8-10
""")
c.room(15, """
0: =5-14 #15-25~2 C19 U22
0: candle(23,w=2,h=7,period=4)
4: o23.5
8: =17-20 t18 o18-19
10: fairy(12,w=3,period=3,group=0)
12: =7-10 o8-9
""")
c.room(16, """
0: =5-13 I14-25~2 C17 q21
0: gloom(0,w=26,top=16,speed=1.5)
3: c22-24 o23
6: fairy(17,w=3,period=3,group=1) o18
8: bauble(10,w=3,len=7,swing=2,period=3)
11: I4-7 q5
13: =9-12 o10-11
""")
c.room(16, """
0: =5-15 #16-25~2 C18 s24
0: lantern(21,w=3,dy=4,speed=3)
6: =16-18 o17
7: #12-13~1 candle(12,w=2,h=3)
11: o12.5
12: fairy(6,w=3,period=4,group=0)
13: =10-12
""")
c.room(15, """
0: =6-16 #17-25~2 #0-3~2 C19 t22 h2
2: S21*7
6: =23-25 o24
8: fairy(18,w=3,period=2,group=0) o19
10: fairy(13,w=3,period=2,group=1) o14
12: =7-10 s8
""", dark=True)
c.room(16, """
0: =4-12 I13-25~2 C15 q20 q23
3: =23-25
5: bauble(17,w=3,len=8,swing=2.5,period=4)
8: bauble(11,w=3,len=8,swing=2.5,period=4,phase=.5)
10: o9
11: I4-7 o5-6
13: =9-13 b11 o10-12
""")
c.room(15, """
0: =6-16 #17-25~2 C19 f23
1: |25*6
4: o25
7: =20-23 s22
8: lantern(15,w=3,dx=-7,dy=2,speed=3)
10: o12
12: =10-14 t12 o11-13
""")
c.room(16, """
0: =6-16 #17-25~2 C20 h23
0: candle(18,w=2,h=1)
3: fairy(22,w=3,period=3,group=0) o23
5: fairy(18,w=3,period=3,group=1)
8: bauble(20,w=3,len=6,swing=2,period=3)
11: =14-17 b15 o15-16
13: =8-12 o9-11
""")
c.room(16, """
0: =4-13 I14-25~2 C16 q20
0: gloom(0,w=26,top=16,speed=1.5)
3: =23-25 o24
5: c19-21 o20
8: bauble(14,w=3,len=7,swing=2,period=4)
11: fairy(9,w=3,period=4,group=0) o10
13: =13-16 o14-15
""")
c.room(16, """
0: =7-18 #0-6~2 #19-25~2 C21
3: =22-25 q23
5: |20*6
7: o20
10: =15-18 s16
11: lantern(11,w=2,dx=-6,dy=1,speed=4)
12: =1-4 o2-3
13: =7-11 o8-10
""")
c.finish(23, """
0: =9-18 #0-8~2 #19-25~2 C20
""")
