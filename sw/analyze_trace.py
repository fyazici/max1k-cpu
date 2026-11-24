from collections import namedtuple, defaultdict
import bisect
from itertools import islice
import math

def analyze():
  with open("bin/riscv_doom_dump.S", "r") as f:
    s_file = f.readlines()

  f_rec = namedtuple("f_rec", ["addr", "name"])

  f_map = []
  i_map = {}
  for l in s_file:
    if l.startswith("00"):
      l = l.strip()
      f_map.append(f_rec(addr=int(l[0:8], base=16), name=l[10:-2]))
    else:
      try:
        l = l.strip().split()
        if l[0][-1] == ":":
          i_map[int(l[0][:-1], base=16)] = l[2].strip()
      except:
        pass

  # print(len(i_map), i_map[0])

  # print(len(f_map), f_map[:10])

  with open("trace_pp.txt", "r") as f:
    t_file = f.readlines()

  t_list = []
  for l in t_file:
    l = l.strip()
    if l.startswith("00") and len(l) == 8:
      t_list.append(int(l[0:8], base=16))

  t_pc = defaultdict(int)
  for t in t_list:
    t_pc[t] += 1

  pc_hist = dict(sorted(t_pc.items(), key=lambda x: x[1], reverse=True))
  for k, v in islice(pc_hist.items(), 10):
    vv = 100 * v / len(t_list)
    print(f"{k:8x} : {'*' * int(vv)} ({v}, {vv:.2f}%)")

  # exit()

  t_insn = defaultdict(int)
  for t in t_list:
    try:
      t_insn[i_map[t]] += 1
    except:
      pass

  insn_hist = dict(sorted(t_insn.items(), key=lambda x: x[1], reverse=True))
  for k, v in insn_hist.items():
    vv = 100 * v / len(t_list)
    print(f"{k:10} : {'*' * int(vv)} ({v}, {vv:.2f}%)")

  # exit()

  t_func = []
  for t in t_list:
    idx = bisect.bisect_left(f_map, t, key=lambda x: x.addr)
    t_func.append((t, f_map[idx - 1]))

  # print(len(t_func), t_func[:10])

  freqs = defaultdict(int)
  for t in t_func:
    freqs[t[1].name] += 1

  freqs = dict(sorted(freqs.items(), key=lambda x: x[1], reverse=True))
  for k, v in islice(freqs.items(), 10):
    vv = 100 * v / len(t_func)
    print(f"{k:30} : {'*' * int(vv)} ({v}, {vv:.2f}%)")

  

if __name__ == "__main__":
  analyze()