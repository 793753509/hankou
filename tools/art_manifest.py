"""Refresh the project art inventory after baking. Default to a read-only preview."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
from tempfile import NamedTemporaryFile
import wave

import canopy
from fontTools.ttLib import TTFont
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / 'tools/art.json'
ART = ROOT / 'game/art'
TOWN = 'tools/quarters.py, tools/townscape.py'
PEOPLE = 'tools/variants.py, tools/variants.cpp, tools/people.hpp, tools/wardrobe.hpp, tools/raster.hpp'
BRIDGE = 'tools/suspension.py'
TREES = 'tools/canopy.py'
CITY = 'tools/metro.py, tools/waterside.py, tools/boulevard.py, tools/atlas_city.py, tools/parking.py, tools/parcels.py, tools/plots.json'
FLEET = 'tools/fleet.py, tools/fleet.cpp, tools/traffic.hpp, tools/raster.hpp'
STRIKE = 'tools/melee.py, tools/melee.cpp, tools/people.hpp, tools/raster.hpp'
ENGINE = dict(motor='车辆引擎', horn='鸣笛', crash='碰撞', ignition='启动')
EFFECTS = dict(rattle='响罐', scrap='拆取', signal='电台', **ENGINE)
ROLES = dict(porter='码头工', medic='社区医护', courier='外卖骑手', cook='早点摊师傅', dancer='舞者', guard='轮渡保安')
PROPS = dict(camphor='香樟树', gingko='银杏树', well='水井', bandstand='双檐凉亭', fountain='喷泉',
             sundial='日晷', presscart='报摊推车', tramstop='电车站', kiosk='书报亭', sampan='舢板',
             rope='缆绳', vases='街边陶器', lockers='街边寄存柜', hedge='花篱')
FURNITURE = dict(oven='窑炉', clay='陶坯', camera='照相馆座机', backdrop='照相布景', drum='戏鼓',
                 costume='戏服架', pastry='糕点柜', press='印刷机', type='活字盘', beacon='航标灯',
                 pool='浴池', orchids='兰花架', mail='分信台', slots='格口柜', velvet='影院座椅',
                 projector='放映机', stretcher='担架床', boat='木船')


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sources(*parts):
    return ', '.join(dict.fromkeys(s for part in parts for s in part.split(', ') if s))


def checksum(item, path, compare):
    require(item['path'] == f'game/art/{path.name}', f'{path.name}: 清单路径不匹配')
    payload = path.read_bytes()
    require(payload, f'{path.name}: 文件为空')
    if compare and item.get('status') not in ('application_icon', 'legacy_unused'):
        require((compare / path.name).read_bytes() == payload, f'{path.name}: 独立目录内容不一致')
    return sha256(payload).hexdigest()


def audio_inventory(entries, art, compare):
    items = {item['id']: item for item in entries}
    require(len(items) == len(entries), '存在重复音频编号')
    for key, role in EFFECTS.items():
        items.setdefault(key, dict(id=key, role=role, path=f'game/art/{key}.wav', source='tools/effects.py',
                                   method='NumPy 合成波形与噪声，写入 PCM WAV', seed=317 if key in ENGINE else 713))
    files = {p.stem: p for p in art.glob('*.wav')}
    require(items.keys() == files.keys(), f'音频缺失或未登记：{sorted(items.keys() ^ files.keys())}')
    for key, item in items.items():
        path = files[key]
        digest = checksum(item, path, compare)
        with wave.open(str(path), 'rb') as sound:
            channels, width, rate, frames, codec, _ = sound.getparams()
            require((channels, width, rate, codec) == (1, 2, 22050, 'NONE'), f'{key}: 预期单声道 22050 Hz PCM16')
            samples = sound.readframes(frames)
            require(len(samples) == frames * width * channels and any(samples), f'{key}: 波形截断或静音')
        item.setdefault('technical', {}).update(sample_rate=rate, channels=channels, bits=width * 8,
                                               pcm_frames=frames, format='PCM16', loop=key in ('rain', 'motor'))
        verify = item.setdefault('verification', {})
        verify['technical_checks_passed'] = True
        if compare or item.get('sha256') != digest:
            verify['byte_match'] = '当前生成器' if compare else '未复生成比对'
        item['sha256'] = digest
    return [items[key] for key in sorted(items)]


def support_inventory(entries, art, town, compare):
    items = {item['id']: item for item in entries}
    require(len(items) == len(entries), '存在重复的支持文件编号')
    items['scenery']['source'] = sources(items['scenery']['source'], town,TREES)
    items.setdefault('undead', dict(id='undead', path='game/art/undead.json',
                                    role='丧尸造型、方向、动作帧和脚底锚点', source=PEOPLE))
    for key,role,source in [('fleet','车身方向、车座及碰撞轮廓',FLEET),('parking','老城初始停车位置',CITY),
                            ('metro','三镇路网、街区、岸线、山丘与悬索桥',sources(CITY,BRIDGE,TREES)),
                            ('melee','近战姿态与锚点',STRIKE)]:
        items[key]=dict(id=key,path=f'game/art/{key}.json',role=role,source=source)
    files = {p.stem: p for pattern in ('*.json', '*.ttf', '*.txt') for p in art.glob(pattern)}
    require(items.keys() == files.keys(), f'支持文件缺失或未登记：{sorted(items.keys() ^ files.keys())}')
    for key, item in items.items():
        item['sha256'] = checksum(item, files[key], compare)
    require(items['han']['license_file'] == items['font-license']['path']
            and 'SIL OPEN FONT LICENSE Version 1.1' in files['font-license'].read_text(encoding='utf-8'),
            '缺少对应的字体许可')
    with TTFont(files['han']) as font:
        family = font['name'].getDebugName(1)
        cmap = font.getBestCmap()
        require(family and family.startswith('Noto Sans SC') and all(ord(ch) in cmap for ch in '汉口'),
                '中文字体或字形子集不匹配')
        items['han'].setdefault('technical', {}).update(family=family, codepoints=len(cmap))
    return list(items.values())


def scene_roles(scene):
    labels = {}
    for house in scene['addresses']:
        key, name = house['id'], house['name']
        labels[f'ext_{key}'] = name + '外立面与屋顶'
        labels[f'shadow_{key}'] = name + '一楼遮挡剖面'
        for z, floor in enumerate(house['floors']):
            labels[f'room_{key}{z}'] = f"{name}{z+1}层·{floor['title']}"
    labels.update(PROPS)
    labels.update(ferryboat='沿江客轮',launch='沿江小艇')
    labels.update({'obj_' + k: v for k, v in FURNITURE.items()})
    return labels


def describe(item, scene, ground, labels, residents, town):
    key, spec = item['id'], item['technical']
    size = spec['dimensions']
    if key in scene['offsets']:
        require(size == scene['sizes'][key], f'{key}: 尺寸与 scenery.json 不一致')
        spec.update(anchor=[-v for v in scene['offsets'][key]], ground_grid=[24, 12])
        if key in canopy.SPEC:
            kind,index=canopy.SPEC[key]
            item.update(role=canopy.NAMES[kind]+'，树形 '+str(index+1),source=TREES)
            spec.update(collision='game/terrain.gd, game/district.gd',max_colors=20 if kind=='plane' else 14)
            require(spec['alpha'], f'{key}: 树冠必须保留透明背景')
        elif not item.get('role'):
            require(key in labels, f'{key}: 请补充场景素材用途')
            item['role'] = labels[key]
            item['source'] = sources('tools/paint.py, tools/district.py', TOWN,
                                     'tools/doorways.py' if key.startswith(('shadow_', 'ext_')) else '')
            if not key.startswith(('shadow_', 'room_')):
                spec['collision'] = 'game/district.gd, game/art/scenery.json'
    elif key in ground:
        x, y, w, h = ground[key]
        require(size == [w, h], f'{key}: 图块大小与地面索引不一致')
        spec.update(anchor=[-x, -y], ground_grid=[24, 12], world_pixel_origin=[x, y])
        item.setdefault('role', '分区加载的街道、地面及江面图块')
        item['source'] = CITY
    elif key in scene['bridge']:
        layer,x,y,w,h = scene['bridge'][key]
        require(size == [w,h] and spec['alpha'],f'{key}: 桥梁图块尺寸或透明通道不符')
        item.update(role='长江悬索桥'+{'rear':'桥面及远侧缆索','front':'近侧桥塔及吊索','base':'桥墩'}[layer],
                    source=BRIDGE)
        spec.update(anchor=[-x,-y],ground_grid=[24,12],collision='game/terrain.gd, game/fleet.gd')
    elif key == 'doors':
        atlas = scene['door_atlas']
        rows = atlas['rows']
        cols = len(spec['columns'])
        w, h = atlas['cell']
        require(rows == [a['id'] for a in scene['addresses']] and size == [w * cols, h * len(rows) * 2],
                '门板图集与建筑顺序或行列不符')
        spec.update(anchor=atlas['pivot'], cell=[w, h], frames=len(rows) * 2 * cols)
        item['source'] = sources(item['source'], town)
    elif key in ('metromap','panorama'):
        item.update(role={'metromap':'三镇街景详图','panorama':'全城缩略图'}[key],source=sources(CITY,BRIDGE,TREES))
    elif key.startswith(('terrain','suite','block')):
        kind={'terrain':'地形分块','suite':'街边建筑室内','block':'街边建筑外观'}
        item.update(role=kind[key[:-3]]+key[-3:],source=CITY)
        spec['collision']='game/terrain.gd, game/art/metro.json'
    elif key.startswith(('melee','fleet')):
        fleet=key.startswith('fleet')
        frames=scene['sheets'][key]
        for x,y,w,h,dx,dy in frames:
            require(min(x,y,w,h)>0 and x+w<size[0] and y+h<size[1], f'{key}: 动作帧越界')
        item.update(role='车辆与骑手' if fleet else '近战动作',source=FLEET if fleet else STRIKE)
        spec.update(frames=len(frames),directions=32 if fleet else 16,anchor='game/art/'+('fleet' if fleet else 'melee')+'.json')
    elif key in residents:
        name, directions, frames = residents[key]
        for x, y, w, h, dx, dy in frames:
            require(min(x, y, w, h) > 0 and x+w < size[0] and y+h < size[1], f'{key}: 动作帧越界')
        spec.update(frames=len(frames), directions=directions, max_colors=57,
                    anchor='game/art/undead.json · frames[' + key[6:] + ']')
        item.update(role=f'丧尸·{ROLES[name]}，待机、行走、追赶、扑击、起停和倒地', source=PEOPLE)
    require(item.get('role') and item.get('source'), f'{key}: 缺少用途或来源')


def inventory(data, art, compare=None):
    scene = read(art / 'scenery.json')
    metro = read(art / 'metro.json')
    ground = {k: values for k, *values in metro['ground']}
    require(set(metro['types'])==set(metro['foliage'])==set(canopy.SPEC)
            and set(canopy.SPEC)<=set(scene['offsets']), '树木图块、落叶和地图索引不一致')
    scene['bridge']={key:[layer,*values] for layer in ('rear','front','base')
                     for key,*values in metro['bridge'][layer]}
    scene['sheets']={f'melee{i}':frames for i,frames in enumerate(read(art/'melee.json')['turns'])}
    for model in read(art/'fleet.json')['models']:
        scene['sheets'].setdefault('fleet'+str(model['sheet']),[]).extend(model['frames'])
    labels = scene_roles(scene)
    town = TOWN if any(key in scene['offsets'] for key in PROPS) else ''
    data['support'] = support_inventory(data['support'], art, town, compare)
    data['audio'] = audio_inventory(data['audio'], art, compare)
    residents = {}
    cast = read(art / 'undead.json')
    motion = read(art / 'motion.json')
    require(cast['directions'] == motion['directions'] and cast['poses'] == motion['poses']
            and len(cast['frames']) == len(cast['names']) == len(ROLES)
            and set(cast['names']) == ROLES.keys(), '丧尸动作布局和原人物不匹配')
    for i, name in enumerate(cast['names']):
        frames = cast['frames'][i]
        require(len(frames) == cast['directions'] * (cast['poses'] + 10), f'{name}: 缺少动作帧')
        residents[f'undead{i}'] = name, cast['directions'], frames
    source = data['source']
    source['url_or_tool'] = sources(source['url_or_tool'], town, PEOPLE if residents else '', CITY, FLEET, STRIKE, BRIDGE, TREES)
    if source['verification'].startswith('隔离目录使用随包字体'):
        source['verification'] = ('复生成结果以各条目的 byte_match 为准。原始素材核验记录如下。'
                                  + source['verification'])
    for enabled, note in ((TREES,'重绘八类树木、树池和林下植被，各有六种树形。'),(CITY,'新增红色双塔悬索桥，按等距投影逐层绘制。'),(CITY,'新增武汉三镇地形、可驾驶车辆、近战动作和车声。'),(town, '新增南北街区、室内陈设、园林及沿街设施。'),
                          (residents, '新增六种生前职业造型，复用原有动作与鞋底锚点。'),
                          (EFFECTS, '新增响罐、拆取和电台三种合成音效。')):
        if enabled and note not in source['history']:
            source['history'] += note

    items = {a['id']: a for a in data['assets']}
    require(len(items) == len(data['assets']), '存在重复的 PNG 编号')
    files = {p.stem: p for p in art.glob('*.png')}
    missing = (set(items) | set(scene['offsets']) | set(ground) | set(scene['bridge']) | set(residents)) - files.keys()
    require(not missing, f'清单或场景引用了缺失的 PNG：{sorted(missing)}')
    for key, path in sorted(files.items()):
        item = items.setdefault(key, dict(id=key, path=f'game/art/{path.name}'))
        digest = checksum(item, path, compare)
        spec = item.setdefault('technical', dict(frames=1, filtering='nearest', mipmaps=False))
        with Image.open(path) as im:
            im.load()
            require(im.format == 'PNG' and im.getbbox(), f'{key}: 无效或空白 PNG')
            alpha = 'A' in im.getbands() or 'transparency' in im.info
            spec.update(dimensions=list(im.size), alpha=alpha)
            describe(item, scene, ground, labels, residents, town)
            if 'max_colors' in spec:
                require(im.convert('RGBA').getcolors(spec['max_colors']) is not None, f'{key}: 色板超限')
        verify = item.setdefault('verification', {})
        if item.get('sha256') != digest:
            # A new hash cannot inherit playtest or reproduction claims from a prior file.
            verify.update(byte_match='未复生成比对', native_scale_reviewed=False,
                          in_engine_reviewed=False, device_reviewed=False)
        if compare and item.get('status') not in ('application_icon', 'legacy_unused'):
            verify['byte_match'] = '当前生成器'
        imported = path.with_suffix('.png.import')
        if imported.exists():
            require('mipmaps/generate=false' in imported.read_text(), f'{key}: 请关闭 mipmaps')
        verify['technical_checks_passed'] = imported.is_file()
        item['sha256'] = digest
    data['assets'] = [items[key] for key in sorted(items)]
    return data


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument('--write', action='store_true', help='确认生成后更新 tools/art.json')
    mode.add_argument('--check', action='store_true', help='清单不一致时返回非零退出码')
    cli.add_argument('--compare', type=Path, metavar='DIR', help='可选，独立复生成的 game/art 目录')
    args = cli.parse_args()
    if args.compare and args.compare.resolve() == ART.resolve():
        cli.error('复生成目录不能是原目录')
    original = MANIFEST.read_text(encoding='utf-8')
    data = inventory(json.loads(original), ART, args.compare)
    updated = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
    previous = {v['id']: v for v in json.loads(original)['assets']}
    added = sum(v['id'] not in previous for v in data['assets'])
    changed = sum(v['id'] in previous and v != previous[v['id']] for v in data['assets'])
    print(f"PNG {len(data['assets'])} 张，新增 {added} 张，更新 {changed} 条。"
          f"音频 {len(data['audio'])} 条，支持文件 {len(data['support'])} 个。")
    if original == updated:
        print('清单一致。')
    elif args.write:
        with NamedTemporaryFile('w', encoding='utf-8', dir=MANIFEST.parent, delete=False) as f:
            f.write(updated)
        tmp = Path(f.name)
        tmp.chmod(MANIFEST.stat().st_mode & 0o777)
        tmp.replace(MANIFEST)
        print('已更新 tools/art.json。')
    else:
        print('清单需要更新。使用 --write 写入。')
        if args.check:
            raise SystemExit(1)


if __name__ == '__main__':
    main()
