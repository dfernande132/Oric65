import re,sys
p=sys.argv[1]; L=open(p).read().split('\n')
out=[]; seen_alu=False; in_t65=False
for l in L:
    if l.startswith('module t65'): in_t65=True; seen_alu=False
    elif l.startswith('module '): in_t65=False
    if in_t65 and l.strip()=='wire [7:0] alu_q;':
        if seen_alu: continue
        seen_alu=True
    if in_t65 and l.strip()=='assign alu_q = alu_q; // (signal)': continue
    out.append(l)
s='\n'.join(out)
s=s.replace('.MIX(psg_a_MIX)','.mix(psg_a_MIX)').replace('.A(psg_a_A)','.a(psg_a_A)').replace('.B(psg_a_B)','.b(psg_a_B)').replace('.C(psg_a_C)','.c(psg_a_C)')
open(p,'w').write(s)
