# Manuscript Values

Generated: 2026-06-04 13:38:13

## Figure 3: nearest-neighbor Ti-O distances

| label | mean (A) | std (A) | bootstrap SE (A) | W1 to HSE06 ref (A) | W1 to r2SCAN ref (A) | samples |
|---|---:|---:|---:|---:|---:|---:|
| Foundation MACE MD | 1.8711 | 0.0349 | 0.0004 | 0.0538 | 0.0382 | 36000 |
| PBE-adapted MACE MD | 1.8242 | 0.0380 | 0.0006 | 0.0069 | 0.0087 | 8000 |
| r2SCAN-adapted MACE MD | 1.8332 | 0.0376 | 0.0007 | 0.0159 | 0.0008 | 8000 |
| HSE06-adapted MACE MD | 1.8178 | 0.0385 | 0.0007 | 0.0009 | 0.0151 | 8000 |
| HSE06 SLHMC accepted | 1.8173 | 0.0387 | 0.0007 | 0.0000 | 0.0156 | 9600 |
| r2SCAN SLHMC accepted | 1.8329 | 0.0368 | 0.0005 | 0.0156 | 0.0000 | 9600 |


## Figure 5: HSE06 pair-RDF peak positions

| pair | dataset | peak r (A) | peak r SE (A) | peak g | coordination | coordination SE |
|---|---|---:|---:|---:|---:|---:|
| TiTi | HSE06 SLHMC accepted | 3.584 | 0.027 | 7.151 | — | — |
| TiTi | PBE-adapted MACE MD | 3.581 | 0.022 | 5.126 | — | — |
| TiTi | HSE06-adapted MACE MD | 3.581 | 0.014 | 6.243 | — | — |
| OO | HSE06 SLHMC accepted | 2.801 | 0.011 | 7.638 | — | — |
| OO | PBE-adapted MACE MD | 2.787 | 0.007 | 6.383 | — | — |
| OO | HSE06-adapted MACE MD | 2.779 | 0.008 | 6.869 | — | — |
| TiO | HSE06 SLHMC accepted | 1.883 | 0.014 | 8.162 | 6.000 | 0.000 |
| TiO | PBE-adapted MACE MD | 1.874 | 0.012 | 6.995 | 6.000 | 0.000 |
| TiO | HSE06-adapted MACE MD | 1.876 | 0.013 | 6.853 | 5.999 | 0.000 |

Suggested text values:
- Ti-O first peak: 1.883 A in HSE06 SLHMC and 1.876 A in HSE06-adapted MACE MD.

## Table 1 Ti-O peak metrics

| label | ensemble | peak r (A) | peak r SE (A) | legacy peak SE (A) | coordination | coordination SE |
|---|---|---:|---:|---:|---:|---:|
| Foundation MACE control | NVT 300 K | 1.9491 | 0.0056 | 0.0076 | 6.0000 | 0.0000 |
| PBE-adapted MACE MD | NVT 300 K | 1.8736 | 0.0122 | 0.0134 | 6.0000 | 0.0000 |
| r^2SCAN-adapted MACE MD | NVT 300 K | 1.8874 | 0.0145 | 0.0153 | 6.0000 | 0.0000 |
| HSE06-adapted MACE MD | NVT 300 K | 1.8757 | 0.0128 | 0.0136 | 5.9994 | 0.0003 |
| r^2SCAN SLHMC accepted-state reference | NVT 300 K | 1.8949 | 0.0233 | 0.0234 | 5.9999 | 0.0001 |
| HSE06 SLHMC accepted-state reference | NVT 300 K | 1.8832 | 0.0143 | 0.0147 | 5.9999 | 0.0001 |
| PBE-adapted MACE MD | NPT ambient pressure | 1.8769 | 0.0117 | 0.0128 | 5.9776 | 0.0035 |
| PBE SLHMC NPT reference | NPT ambient pressure | 1.9551 | 0.0002 | 0.0000 | 5.9883 | 0.0037 |
| HSE06-adapted MACE MD | NPT ambient pressure | 1.8761 | 0.0067 | 0.0075 | 5.9967 | 0.0012 |
| HSE06 SLHMC NPT reference | NPT ambient pressure | 1.9552 | 0.0073 | 0.0078 | 6.0000 | 0.0000 |

## Figure 2: forward RMSE

| functional | first step | first force RMSE (meV/A) | final step | final force RMSE (meV/A) | final energy RMSE (meV/atom) |
|---|---:|---:|---:|---:|---:|
| HSE06 | 30 | 103.3 | 390 | 17.9 | 0.86 |
| PBE | 30 | 101.4 | 390 | 24.7 | 2.80 |
| r2SCAN | 30 | 98.1 | 390 | 20.9 | 1.18 |

## Figure 6: NPT cell values

| series | step | a (A) | a SE | b (A) | b SE | c (A) | c SE | V/f.u. (A^3) | V/f.u. SE |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| HSE06-trained MACE | 600 | 9.220 | 0.012 | 9.237 | 0.012 | 5.889 | 0.001 | 31.348 | 0.058 |
| PBE-trained MACE | 600 | 9.416 | 0.011 | 9.392 | 0.007 | 5.973 | 0.009 | 33.012 | 0.068 |
| HSE06 SLHMC target | 600 | 9.204 | 0.013 | 9.155 | 0.012 | 5.963 | 0.011 | 31.401 | 0.083 |
| PBE SLHMC target | 600 | 9.340 | 0.007 | 9.355 | 0.009 | 6.027 | 0.007 | 32.912 | 0.055 |

## SLHMC acceptance statistics

| ensemble | functional | final cycle | final moves | cumulative acceptance |
|---|---|---:|---:|---:|
| NVT 300 K | PBE | 570 | 128 | 0.684 |
| NVT 300 K | r2SCAN | 570 | 128 | 0.735 |
| NVT 300 K | HSE06 | 570 | 128 | 0.747 |
| NPT 600 K | PBE | 600 | 64 | 0.262 |
| NPT 600 K | HSE06 | 600 | 16 | 0.188 |

