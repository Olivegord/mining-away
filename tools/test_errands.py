"""Foreman's board and supply crates: rules, profile migration and the real server with API doubles."""
import pathlib,subprocess,sys,tempfile
from build import ROOT,bundle,client_bundle
luau=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else '/private/tmp/mining-away-luau')
subprocess.run([str(luau/'luau'),str(ROOT/'tests/errands.spec.lua')],check=True)
subprocess.run([str(luau/'luau-compile'),str(ROOT/'src/TacticalHUD.lua')],stdout=subprocess.DEVNULL,check=True)
with tempfile.TemporaryDirectory(prefix='mining-errands-') as directory:
    base=(ROOT/'tests/mock-roblox.lua').read_text()+'\n'+(ROOT/'tests/gadget-server.setup.lua').read_text()+'\n'+bundle()
    fixtures={'server':base+'\n;(function()\n'+(ROOT/'tests/errands-server.integration.lua').read_text()+'\nend)()','client':client_bundle()}
    for name,source in fixtures.items():
        path=pathlib.Path(directory)/(name+'.lua');path.write_text(source)
        subprocess.run([str(luau/'luau-compile'),str(path)],stdout=subprocess.DEVNULL,check=True)
        if name!='client':subprocess.run([str(luau/'luau'),str(path)],check=True)
print('PASS foreman board and supply crates using API doubles; client bundle and HUD compiled. Studio play, visuals and fun NOT VERIFIED.')
