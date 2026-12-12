clc; clear; close all;

%% ===== 输入文件 =====
% 落地后的图：有起落架/炮管
landedPath = 'KunPengShuttle_east.png';

% Skyfaller / 飞行图：没有起落架/炮管
skyPath = 'KunPengShuttleSkyfaller_east.png';

%% ===== 输出文件 =====
outLandingGearPath = 'CAT_pelican_landingGear_full.png';
outBarrelPath      = 'CAT_pelican_barrel_full.png';
outDebugPath       = 'CAT_pelican_deploy_parts_debug.png';

%% ===== 读取 RGBA =====
[landedRGB, landedA] = readPngRgba(landedPath);
[skyRGB, skyA]       = readPngRgba(skyPath);

[h1, w1, ~] = size(landedRGB);
[h2, w2, ~] = size(skyRGB);

if h1 ~= h2 || w1 ~= w2
    error('两张图尺寸不一致：landed=%dx%d, sky=%dx%d', h1, w1, h2, w2);
end

fprintf('Image size: %d x %d\n', w1, h1);

%% ===== 用 alpha 差分找“落地图有、skyfaller 没有”的部件 =====
alphaTh = 10 / 255;

extraMask = landedA > alphaTh & skyA < alphaTh;

fprintf('Total extra pixels: %d\n', nnz(extraMask));

if nnz(extraMask) == 0
    error(['没有检测到额外部件。请检查：', newline, ...
           '1. landedPath 是否是有起落架/炮管的落地图；', newline, ...
           '2. skyPath 是否是无起落架/炮管的 Skyfaller 图；', newline, ...
           '3. 两张图是否都有透明 alpha 通道。']);
end

%% ===== 用宽松区域把 extraMask 分成起落架和炮管 =====
% 坐标格式：[x, y, width, height]
% x/y 是图像坐标，左上角为原点附近。这里给的是宽松框，方便容纳抗锯齿边缘。
%
% 这两个框是按你当前 1994x1403 图估的：
% 起落架/滑轨大约在底部中间。
% 炮管/伸出件大约在右下前部。

landingGearBox = [480, 990, 720, 160];
barrelBox      = [1480, 930, 360, 120];

landingGearMask = extraMask & makeBoxMask(size(extraMask), landingGearBox);
barrelMask      = extraMask & makeBoxMask(size(extraMask), barrelBox);

fprintf('Landing gear pixels: %d\n', nnz(landingGearMask));
fprintf('Barrel pixels      : %d\n', nnz(barrelMask));

if nnz(landingGearMask) == 0
    warning('起落架区域为空。需要调整 landingGearBox。');
end

if nnz(barrelMask) == 0
    warning('炮管区域为空。需要调整 barrelBox。');
end

%% ===== 生成全画布透明贴图 =====
writeFullCanvasPart(landedRGB, landedA, landingGearMask, outLandingGearPath);
writeFullCanvasPart(landedRGB, landedA, barrelMask, outBarrelPath);

fprintf('Saved: %s\n', outLandingGearPath);
fprintf('Saved: %s\n', outBarrelPath);

%% ===== 生成 debug 预览图 =====
debugRGB = landedRGB * 0.18;
debugA = max(landedA * 0.35, 0.15);

% 起落架标红
debugRGB = paintMaskColor(debugRGB, landingGearMask, [1.0, 0.10, 0.10]);

% 炮管标绿
debugRGB = paintMaskColor(debugRGB, barrelMask, [0.10, 1.0, 0.10]);

imwrite(debugRGB, outDebugPath, 'Alpha', clamp01(debugA));
fprintf('Saved debug preview: %s\n', outDebugPath);

figure('Name', 'Deploy Parts Debug');
imshow(debugRGB, 'InitialMagnification', 'fit');
title('Red = landing gear, Green = barrel');

%% ===== 局部函数 =====

function [rgb, alpha] = readPngRgba(path)
    if ~isfile(path)
        error('找不到文件：%s', path);
    end

    [img, ~, alpha] = imread(path);
    img = im2double(img);

    if size(img, 3) == 1
        rgb = repmat(img, 1, 1, 3);
    else
        rgb = img(:, :, 1:3);
    end

    if isempty(alpha)
        error('PNG 没有 alpha 通道：%s', path);
    end

    alpha = im2double(alpha);
end

function mask = makeBoxMask(maskSize, box)
    h = maskSize(1);
    w = maskSize(2);

    x = round(box(1));
    y = round(box(2));
    bw = round(box(3));
    bh = round(box(4));

    x1 = max(1, x);
    y1 = max(1, y);
    x2 = min(w, x + bw - 1);
    y2 = min(h, y + bh - 1);

    mask = false(h, w);

    if x2 >= x1 && y2 >= y1
        mask(y1:y2, x1:x2) = true;
    end
end

function writeFullCanvasPart(srcRGB, srcA, partMask, outPath)
    outRGB = zeros(size(srcRGB));
    outA = zeros(size(srcA));

    for c = 1:3
        srcChannel = srcRGB(:, :, c);
        outChannel = outRGB(:, :, c);
        outChannel(partMask) = srcChannel(partMask);
        outRGB(:, :, c) = outChannel;
    end

    outA(partMask) = srcA(partMask);

    imwrite(clamp01(outRGB), outPath, 'Alpha', clamp01(outA));
end

function rgb = paintMaskColor(rgb, mask, color)
    for c = 1:3
        channel = rgb(:, :, c);
        channel(mask) = color(c);
        rgb(:, :, c) = channel;
    end
end

function y = clamp01(x)
    y = min(max(x, 0), 1);
end