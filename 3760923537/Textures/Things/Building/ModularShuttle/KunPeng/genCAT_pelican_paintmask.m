clc; clear; close all;

%% ===== 路径设置 =====
rootDir = pwd;

basePath      = fullfile(rootDir, 'CAT_pelican.png');       % 标准舰体图，用它的 alpha 裁剪 mask
primaryPath   = fullfile(rootDir, 'CAT_pelicanm.png');      % 主色 mask，红色图
secondaryPath = fullfile(rootDir, '副色.png');              % 副色 mask
accentPath    = fullfile(rootDir, '强调色.png');            % 强调色 mask

outMaskPath   = fullfile(rootDir, 'CAT_pelican_paintmask.png');
outPreview    = fullfile(rootDir, 'CAT_pelican_paintmask_preview.png');

%% ===== 读取图片 =====
[baseRGB, baseA] = readPngRgba(basePath);
[priRGB,  priA ] = readPngRgba(primaryPath);
[secRGB,  secA ] = readPngRgba(secondaryPath);
[accRGB,  accA ] = readPngRgba(accentPath);

%% ===== 尺寸检查 =====
assertSameSize(baseRGB, priRGB,  'CAT_pelican.png', 'CAT_pelicanm.png');
assertSameSize(baseRGB, secRGB,  'CAT_pelican.png', '副色.png');
assertSameSize(baseRGB, accRGB,  'CAT_pelican.png', '强调色.png');

if isempty(baseA)
    error('CAT_pelican.png 没有 alpha 通道。请让画师导出透明背景 PNG，否则无法可靠裁剪 hull 范围。');
end

hullA = clamp01(baseA);

%% ===== 从三张 mask 提取原始通道 =====
% 主色：CAT_pelicanm.png 是红色 mask。
% 注意：它外部背景也是红色，所以必须乘以 hull alpha 裁掉外部区域。
primaryRaw = priRGB(:,:,1);

% 副色/强调色：通常是白/灰图，取最大通道作为 mask 强度。
secondaryRaw = max(secRGB, [], 3);
accentRaw    = max(accRGB, [], 3);

% 如果 mask 有有效 alpha，则也乘进去。
if ~isempty(priA) && hasUsefulAlpha(priA)
    primaryRaw = primaryRaw .* priA;
end
if ~isempty(secA) && hasUsefulAlpha(secA)
    secondaryRaw = secondaryRaw .* secA;
end
if ~isempty(accA) && hasUsefulAlpha(accA)
    accentRaw = accentRaw .* accA;
end

%% ===== 用 hull alpha 裁剪到舰体范围内 =====
primaryRaw   = clamp01(primaryRaw   .* hullA);
secondaryRaw = clamp01(secondaryRaw .* hullA);
accentRaw    = clamp01(accentRaw    .* hullA);

%% ===== 去掉极弱噪点，但保留抗锯齿边缘 =====
lowCut = 0.02;

primaryRaw(primaryRaw < lowCut)     = 0;
secondaryRaw(secondaryRaw < lowCut) = 0;
accentRaw(accentRaw < lowCut)       = 0;

%% ===== 通道优先级处理 =====
% 目的：避免同一个像素同时吃主色+副色+强调色，导致颜色变脏。
% 优先级：强调色 > 副色 > 主色。

accentMask = accentRaw;

secondaryMask = secondaryRaw .* (1 - accentMask);

primaryMask = primaryRaw .* (1 - max(secondaryMask, accentMask));

primaryMask   = clamp01(primaryMask);
secondaryMask = clamp01(secondaryMask);
accentMask    = clamp01(accentMask);

%% ===== 生成 RGB paint mask =====
paintMaskRGB = cat(3, primaryMask, secondaryMask, accentMask);

% Alpha 表示总涂装区域
paintMaskA = max(max(primaryMask, secondaryMask), accentMask);
paintMaskA = clamp01(paintMaskA);

%% ===== 保存运行时 mask =====
imwrite(paintMaskRGB, outMaskPath, 'Alpha', paintMaskA);

fprintf('已生成 paint mask：%s\n', outMaskPath);

%% ===== 生成检查预览图 =====
% 预览色只是方便人工检查，不是最终涂装颜色。
previewPrimary   = [0.9, 0.1, 0.1];
previewSecondary = [0.1, 0.8, 0.1];
previewAccent    = [0.1, 0.4, 1.0];

previewColor = zeros(size(baseRGB));
for c = 1:3
    previewColor(:,:,c) = ...
        previewPrimary(c)   * primaryMask + ...
        previewSecondary(c) * secondaryMask + ...
        previewAccent(c)    * accentMask;
end

overlayStrength = 0.75;
previewRGB = baseRGB .* (1 - paintMaskA * overlayStrength) + ...
             previewColor .* (paintMaskA * overlayStrength);

imwrite(previewRGB, outPreview, 'Alpha', hullA);

fprintf('已生成预览图：%s\n', outPreview);

%% ===== 显示检查 =====
figure('Name', 'Paint Mask Check');

subplot(2,3,1);
imshow(baseRGB, 'InitialMagnification', 'fit');
title('CAT\_pelican');

subplot(2,3,2);
imshow(primaryMask, 'InitialMagnification', 'fit');
title('R: Primary');

subplot(2,3,3);
imshow(secondaryMask, 'InitialMagnification', 'fit');
title('G: Secondary');

subplot(2,3,4);
imshow(accentMask, 'InitialMagnification', 'fit');
title('B: Accent');

subplot(2,3,5);
imshow(paintMaskA, 'InitialMagnification', 'fit');
title('Alpha');

subplot(2,3,6);
imshow(previewRGB, 'InitialMagnification', 'fit');
title('Preview');

%% ===== 本脚本用到的局部函数 =====
function [rgb, alpha] = readPngRgba(path)
    if ~isfile(path)
        error('找不到文件：%s', path);
    end

    [img, map, alpha] = imread(path);

    if ~isempty(map)
        img = ind2rgb(img, map);
    end

    img = im2double(img);

    if size(img, 3) == 1
        rgb = repmat(img, 1, 1, 3);
    else
        rgb = img(:,:,1:3);
    end

    if isempty(alpha)
        alpha = [];
    else
        alpha = im2double(alpha);
    end
end

function assertSameSize(a, b, nameA, nameB)
    sa = size(a);
    sb = size(b);

    if sa(1) ~= sb(1) || sa(2) ~= sb(2)
        error('%s 和 %s 尺寸不一致：%s vs %s', ...
            nameA, nameB, mat2str(sa), mat2str(sb));
    end
end

function y = clamp01(x)
    y = min(max(x, 0), 1);
end

function tf = hasUsefulAlpha(a)
    a = im2double(a);
    tf = max(a(:)) - min(a(:)) > 0.01;
end