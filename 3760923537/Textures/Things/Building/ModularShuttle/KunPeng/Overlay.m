clc; clear; close all;

copyfile('KungPengV2.png', 'KunPengShuttle_east.png');

% West currently uses a temporary horizontal mirror of East, and North/South
% use true direction-authored artwork. Do not copy the east-authored
% composite over KunPengShuttle_west.png, KunPengShuttle_north.png, or
% KunPengShuttle_south.png.

%% ===== 路径设置 =====
basePath = 'pelican_display.png';   % 底图（有起落架）
topPath  = 'CAT_pelican.png';       % 上层图（有完整装饰）
outPath  = 'KungPengV2.png';        % 输出图

%% ===== 读取图片 =====
[baseRGB, ~, baseAlpha] = imread(basePath);
[topRGB,  ~, topAlpha ] = imread(topPath);

% 转成 double，方便计算
baseRGB = im2double(baseRGB);
topRGB  = im2double(topRGB);

% 如果没有 alpha，则默认全不透明
if isempty(baseAlpha)
    baseAlpha = uint8(255 * ones(size(baseRGB,1), size(baseRGB,2)));
end
if isempty(topAlpha)
    topAlpha = uint8(255 * ones(size(topRGB,1), size(topRGB,2)));
end

baseAlpha = im2double(baseAlpha);
topAlpha  = im2double(topAlpha);

%% ===== 尺寸检查 =====
[h1, w1, ~] = size(baseRGB);
[h2, w2, ~] = size(topRGB);

if h1 ~= h2 || w1 ~= w2
    error('两张图尺寸不一致：pelican_display = %dx%d, CAT_pelican = %dx%d', ...
        h1, w1, h2, w2);
end

%% ===== Alpha合成：top 覆盖到底图 base 上 =====
% 输出alpha
outAlpha = topAlpha + baseAlpha .* (1 - topAlpha);

% 为避免除0，加一个极小值
epsVal = 1e-8;
outRGB = zeros(size(baseRGB));

for c = 1:3
    outRGB(:,:,c) = ( ...
        topRGB(:,:,c)  .* topAlpha + ...
        baseRGB(:,:,c) .* baseAlpha .* (1 - topAlpha) ) ...
        ./ max(outAlpha, epsVal);
end

%% ===== 保存结果 =====
imwrite(outRGB, outPath, 'Alpha', outAlpha);

fprintf('合成完成，输出文件：%s\n', outPath);

%% ===== 可视化检查 =====
figure;
subplot(1,3,1);
imshow(baseRGB, 'InitialMagnification', 'fit');
title('底图 pelican\_display');

subplot(1,3,2);
imshow(topRGB, 'InitialMagnification', 'fit');
title('上层 CAT\_pelican');

subplot(1,3,3);
imshow(outRGB, 'InitialMagnification', 'fit');
title('合成结果 KungPengV2');
