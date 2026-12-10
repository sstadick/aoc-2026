1 lnum=0
2 dim mxs(2)
3 dim hist(1000)
4 dim nums(2)
10 open 2,11,2,"day1,s,r"
20 get#2,a$:s=st
30 if s<>0 and s<>64 then print "read error";s: close 2: end
40 if a$<>chr$(10) then goto 50
41 hist(lnum)=hist(lnum)+1
49 lnum=0: goto 60
50 lnum=(lnum*10)+val(a$)
60 if s=0 then 20
70 for i=0 to 1000
80 c=hist(i):if c=0 then 150
120 if c<mxs(0) then goto 130
121 mxs(2)=mxs(1):nums(2)=nums(1)
122 mxs(1)=mxs(0):nums(1)=nums(0)
123 mxs(0)=c:nums(0)=i
124 goto 150
130 if c<mxs(1) then goto 140
131 mxs(2)=mxs(1):nums(2)=nums(1)
132 mxs(1)=c:nums(1)=i
133 goto 150
140 if c<mxs(2) then goto 150
141 mxs(2)=c:nums(2)=i
150 next i
160 for i=0 to 2: print nums(i): next i
170 print "answer: "; nums(0)*nums(1)*nums(2)
200 close 2:end
