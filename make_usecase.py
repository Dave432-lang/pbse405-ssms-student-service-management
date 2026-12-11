import math, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Ellipse, Rectangle, FancyBboxPatch, Polygon, Circle

NAVY, GOLD, LIGHT, GREY = "#1F3A5F", "#C8962E", "#EEF2F7", "#8A97A8"
A, B = 112, 38   # ellipse half-width, half-height

uc = {  # id: (x, y, label)
 "UC-01": (850, 250, "UC-01\nSign in"),
 "UC-02": (400, 250, "UC-02\nActivate account"),
 "UC-03": (400, 390, "UC-03\nSubmit service request"),
 "UC-04": (660, 300, "UC-04\nUpload supporting\ndocument"),
 "UC-05": (400, 510, "UC-05\nTrack service request"),
 "UC-06": (400, 630, "UC-06\nReceive notification"),
 "UC-07": (400, 790, "UC-07\nView department\nrequest queue"),
 "UC-08": (400, 910, "UC-08\nUpdate request status"),
 "UC-09": (400, 1030, "UC-09\nResolve service request"),
 "UC-12": (1330, 300, "UC-12\nMonitor departmental\nperformance"),
 "UC-11": (1050, 300, "UC-11\nReassign service\nrequest"),
 "UC-13": (1330, 420, "UC-13\nGenerate departmental\nreport"),
 "UC-14": (1050, 420, "UC-14\nExport report"),
 "UC-21": (1330, 660, "UC-21\nView audit log"),
 "UC-10": (1330, 540, "UC-10\nAssign service request"),
 "UC-17": (1330, 800, "UC-17\nManage user accounts"),
 "UC-18": (1330, 900, "UC-18\nManage user roles"),
 "UC-19": (1330, 1000, "UC-19\nManage departments"),
 "UC-20": (1330, 1100, "UC-20\nManage service\ncategories"),
 "UC-16": (850, 700, "UC-16\nNotify student"),
}
actors = {  # id: (x, y, label)
 "S": (110, 450, "Student"), "O": (110, 910, "Departmental\nOfficer"),
 "V": (1660, 480, "Departmental\nSupervisor"), "A": (1660, 950, "System\nAdministrator"),
 "U": (850, 70, "User"), "E": (1000, 1240, "Email service\n(future, external)"),
}
assoc = [("S","UC-02"),("S","UC-03"),("S","UC-05"),("S","UC-06"),("O","UC-07"),("O","UC-08"),("O","UC-09"),
 ("V","UC-12"),("V","UC-13"),("V","UC-21"),("V","UC-10"),("A","UC-17"),("A","UC-18"),("A","UC-19"),("A","UC-20"),("A","UC-21"),
 ("U","UC-01"),("UC-16","E")]
rel = [("UC-04","UC-03","extend"),("UC-11","UC-12","extend"),("UC-14","UC-13","extend"),
 ("UC-03","UC-16","include"),("UC-08","UC-16","include"),("UC-09","UC-16","include"),("UC-10","UC-16","include")]

def pt(k):
    if k in uc: return uc[k][:2]
    return actors[k][:2]
def edge_pt(frm, to):
    (x1,y1),(x2,y2)=pt(frm),pt(to)
    if frm in uc:
        dx,dy=x2-x1,y2-y1; t=1/math.sqrt((dx/A)**2+(dy/B)**2); return (x1+dx*t,y1+dy*t)
    return (x1,y1+(-22 if y2<y1 else 22)) if abs(x2-x1)<40 else (x1+(30 if x2>x1 else -30), y1)

fig, ax = plt.subplots(figsize=(11.2, 8.8), dpi=220)
ax.set_xlim(0,1800); ax.set_ylim(1400,0); ax.axis("off")
ax.add_patch(FancyBboxPatch((250,150),1230,1020,boxstyle="round,pad=0,rounding_size=12",fc="white",ec=NAVY,lw=1.6))
ax.text(268,174,"Student Service Management System (SSMS)",ha="left",va="center",fontsize=10,fontweight="bold",color=NAVY)

def actor(x,y,label):
    ax.add_patch(Circle((x,y-34),10,fc=LIGHT,ec=NAVY,lw=1.3))
    ax.plot([x,x],[y-24,y+8],color=NAVY,lw=1.3); ax.plot([x-17,x+17],[y-14,y-14],color=NAVY,lw=1.3)
    ax.plot([x,x-14],[y+8,y+32],color=NAVY,lw=1.3); ax.plot([x,x+14],[y+8,y+32],color=NAVY,lw=1.3)
    ax.text(x,y+52,label,ha="center",va="top",fontsize=9,fontweight="bold",color="#1B2430",linespacing=1.15)
for k,(x,y,l) in actors.items(): actor(x,y,l)
for k,(x,y,l) in uc.items():
    ax.add_patch(Ellipse((x,y),2*A,2*B,fc=LIGHT,ec=NAVY,lw=1.3))
    ax.text(x,y,l,ha="center",va="center",fontsize=7.7,color="#1B2430",linespacing=1.12)

for a,b in assoc:
    p1=edge_pt(a,b); p2=edge_pt(b,a)
    ax.plot([p1[0],p2[0]],[p1[1],p2[1]],color=NAVY,lw=1.2)
def arrow(p1,p2,dashed=True,label=None,off=(0,-10)):
    ax.annotate("",xy=p2,xytext=p1,arrowprops=dict(arrowstyle="->",color=NAVY,lw=1.1,ls="--" if dashed else "-",shrinkA=0,shrinkB=0,mutation_scale=11))
    if label:
        ax.text((p1[0]+p2[0])/2+off[0],(p1[1]+p2[1])/2+off[1],"«"+label+"»",ha="center",va="center",fontsize=7.2,color="#1B2430",
                bbox=dict(fc="white",ec="none",pad=0.8))
for a,b,k in rel:
    p1=edge_pt(a,b); p2=edge_pt(b,a)
    arrow(p1,p2,True,k,(0,-12) if abs(p1[1]-p2[1])<20 else (0,0))

def tri(tip,direction):  # hollow triangle pointing along direction
    x,y=tip; d=direction
    if d=="right": pts=[(x,y),(x-24,y-11),(x-24,y+11)]
    else: pts=[(x,y),(x+24,y-11),(x+24,y+11)]
    ax.add_patch(Polygon(pts,closed=True,fc="white",ec=NAVY,lw=1.3))
# generalisation routes outside the boundary
ax.plot([110,110,826],[408,70,70],color=NAVY,lw=1.2); tri((826,70),"right")
ax.plot([98,55,55,110],[876,876,70,70],color=NAVY,lw=1.2)
ax.plot([1660,1660,874],[438,70,70],color=NAVY,lw=1.2); tri((874,70),"left")
ax.plot([1672,1745,1745,1660],[916,916,70,70],color=NAVY,lw=1.2)

ax.add_patch(FancyBboxPatch((40,1205),700,110,boxstyle="round,pad=0,rounding_size=8",fc="#FFF4DC",ec=GOLD,lw=1.2))
ax.text(390,1260,"Audit logging is a cross-cutting rule. Every use case that changes data writes an audit\nentry through AuditService. It has no actor goal of its own, so it is not drawn as an\n«include». Viewing the audit log is use case UC-21.",ha="center",va="center",fontsize=7.4,color="#1B2430",linespacing=1.25)
ax.text(40,1365,"Solid line: association.  Dashed arrow: «include» or «extend» (arrow points to the base use case for «extend», to the included use case for «include»).",fontsize=7.2,color="#55606E",va="center")
plt.savefig("out/01_usecase.png", bbox_inches='tight', pad_inches=0.08); print("png ok")

# ---- draw.io export
import html
cells=[]; ids={}
def cid(k):
    ids.setdefault(k,"n%d"%(len(ids)+2)); return ids[k]
for k,(x,y,l) in uc.items():
    cells.append(f'<mxCell id="{cid(k)}" value="{html.escape(l).replace(chr(10),"&lt;br&gt;")}" style="ellipse;whiteSpace=wrap;html=1;fillColor=#EEF2F7;strokeColor=#1F3A5F;fontSize=11;" vertex="1" parent="1"><mxGeometry x="{x-A}" y="{y-B}" width="{2*A}" height="{2*B}" as="geometry"/></mxCell>')
for k,(x,y,l) in actors.items():
    cells.append(f'<mxCell id="{cid(k)}" value="{html.escape(l).replace(chr(10),"&lt;br&gt;")}" style="shape=umlActor;verticalLabelPosition=bottom;verticalAlign=top;html=1;outlineConnect=0;fontStyle=1;strokeColor=#1F3A5F;fillColor=#EEF2F7;" vertex="1" parent="1"><mxGeometry x="{x-15}" y="{y-40}" width="30" height="60" as="geometry"/></mxCell>')
n=0
for a,b in assoc:
    n+=1; cells.append(f'<mxCell id="e{n}" style="endArrow=none;html=1;strokeColor=#1F3A5F;" edge="1" parent="1" source="{cid(a)}" target="{cid(b)}"><mxGeometry relative="1" as="geometry"/></mxCell>')
for a,b,k in rel:
    n+=1; cells.append(f'<mxCell id="e{n}" value="&lt;&lt;{k}&gt;&gt;" style="endArrow=open;dashed=1;html=1;strokeColor=#1F3A5F;fontSize=10;" edge="1" parent="1" source="{cid(a)}" target="{cid(b)}"><mxGeometry relative="1" as="geometry"/></mxCell>')
for a in "SOVA":
    n+=1; cells.append(f'<mxCell id="e{n}" style="endArrow=block;endFill=0;html=1;strokeColor=#1F3A5F;edgeStyle=orthogonalEdgeStyle;" edge="1" parent="1" source="{cid(a)}" target="{cid("U")}"><mxGeometry relative="1" as="geometry"/></mxCell>')
cells.append('<mxCell id="b1" value="Student Service Management System (SSMS)" style="rounded=1;whiteSpace=wrap;html=1;fillColor=none;strokeColor=#1F3A5F;verticalAlign=top;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="250" y="150" width="1230" height="1020" as="geometry"/></mxCell>')
xml='<mxfile><diagram name="SSMS Use Case Diagram"><mxGraphModel dx="1800" dy="1300" grid="1" gridSize="10" page="1" pageWidth="1800" pageHeight="1340"><root><mxCell id="0"/><mxCell id="1" parent="0"/>'+"".join(cells)+'</root></mxGraphModel></diagram></mxfile>'
open("out/UML_Use_Case_Diagram.drawio","w").write(xml); print("drawio ok")
