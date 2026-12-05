"""Parse se-sync verbose logs, print a summary table, and print RESULT: PASS if every
run certified global optimality (minimum eigenvalue check passed and corrected duality gap small).

Note: upstream computes the SDP objective as 0.5*tr(Y Q Y^T) but the rounded estimate value
Fxhat as tr(Y Q Y^T) (no 0.5), so its printed "Suboptimality bound" equals F(Y). We report the
corrected gap 0.5*Fxhat - F(Y) (absolute and relative)."""
import glob, os, re, sys

d = sys.argv[1]
num = r'([-+0-9.eE]+|nan|-nan|inf)'
def grab(pat, t, conv=float):
    m = re.search(pat, t)
    return conv(m.group(1)) if m else None
rows = []
for f in sorted(glob.glob(os.path.join(d, '*.log'))):
    ds, alg = os.path.basename(f)[:-4].split('__')
    t = open(f, errors='replace').read()
    r = dict(ds=ds, alg=alg,
             n=grab(r'between (\d+) poses', t, int),
             m=grab(r'Loaded (\d+) measurements', t, int),
             sdp=grab(r'Value of SDP solution F\(Y\): ' + num, t),
             fx=grab(r'Value of rounded pose estimate Rhat: ' + num, t),
             lmin=grab(r'Minimum eigenvalue of Q - Lambda\(Y\): ' + num, t),
             time=grab(r'Total elapsed computation time: ' + num, t),
             levels=len(re.findall(r'RIEMANNIAN STAIRCASE \(level', t)),
             outer=sum(int(x) for x in re.findall(r'^Iter:(\d+),', t, re.M)),
             inner=sum(int(x) for x in re.findall(r'innerIter:(\d+),', t)),
             glob='Found global optimum!' in t)
    r['gap'] = r['fx'] / 2 - r['sdp'] if None not in (r['fx'], r['sdp']) else None
    r['rel'] = r['gap'] / abs(r['sdp']) if r['gap'] is not None and r['sdp'] else None
    r['ok'] = r['glob'] and r['rel'] is not None and r['rel'] < 1e-4
    rows.append(r)
fmt = lambda v, s: (s % v) if v is not None else '-'
hdr = ("%-15s %-12s %6s %6s %11s %9s %8s %9s %6s %13s %8s certified"
       % ('dataset', 'algorithm', 'n', 'm', 'f*=F(Y)', 'gap', 'rel.gap', 'lam_min', 'r-lvls', 'outer(inner)', 'time[s]'))
print('\n' + hdr); print('-' * len(hdr))
for r in rows:
    print("%-15s %-12s %6s %6s %11s %9s %8s %9s %6d %13s %8s %s" % (
        r['ds'], r['alg'], fmt(r['n'], '%d'), fmt(r['m'], '%d'), fmt(r['sdp'], '%.4e'),
        fmt(r['gap'], '%.1e'), fmt(r['rel'], '%.0e'), fmt(r['lmin'], '%.1e'), r['levels'],
        '%d (%d)' % (r['outer'], r['inner']), fmt(r['time'], '%.3f'), r['ok']))
nok = sum(r['ok'] for r in rows)
print("\n[demo] %d/%d runs certified globally optimal (min-eig check passed, rel. gap < 1e-4)" % (nok, len(rows)))
print('[demo] RESULT: ' + ('PASS' if rows and nok == len(rows) else 'FAIL'))
