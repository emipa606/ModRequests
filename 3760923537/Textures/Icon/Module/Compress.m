function process_module_icons()
    clc;

    % 当前目录
    rootDir = pwd;
    targetDir = 'temp';

    % raw 图片目录
    rawDir = fullfile(rootDir, [targetDir]);

    % 输出目录：当前目录
    outDir = targetDir;

    % 输出尺寸
    targetSize = [128, 128];

    % 黑色容差：
    % 0 表示只删 RGB=(0,0,0)
    % 建议 20~40。若外圈黑边残留，提高；若误删边框/内部，降低。
    blackTol = 30;

    % 支持的图片格式
    exts = {'*.png', '*.jpg', '*.jpeg', '*.bmp', '*.tif', '*.tiff'};

    if ~exist(rawDir, 'dir')
        error('没有找到 backup 目录：%s', rawDir);
    end

    files = [];
    for i = 1:numel(exts)
        files = [files; dir(fullfile(rawDir, exts{i}))]; %#ok<AGROW>
    end

    if isempty(files)
        error('backup 目录下没有找到图片文件。');
    end

    fprintf('找到 %d 张图片。\n', numel(files));

    for i = 1:numel(files)
        inPath = fullfile(files(i).folder, files(i).name);
        [~, baseName, ~] = fileparts(files(i).name);

        % 输出统一使用 png，因为 png 支持透明通道
        outPath = fullfile(outDir, [baseName, '.png']);

        fprintf('[%d/%d] %s -> %s\n', ...
            i, numel(files), files(i).name, [baseName, '.png']);

        [rgb, alpha] = readImageAsRGBA(inPath);

        % 找出近黑色像素
        % 只用 max(R,G,B) 判断，避免 RGB 不是严格 000 的情况
        darkMask = max(double(rgb), [], 3) <= blackTol;

        % 从图像四条边开始 flood fill，只删除与边缘连通的近黑区域
        % 这样不会误删边框内部的黑色面板
        outsideMask = floodFillFromEdges(darkMask);

        % 外部黑色区域设为透明
        alpha(outsideMask) = 0;

        % 缩放，同时避免透明黑边污染 cyan 边框
        [rgbSmall, alphaSmall] = resizeRGBA(rgb, alpha, targetSize);

        imwrite(rgbSmall, outPath, 'Alpha', alphaSmall);
    end

    fprintf('\n处理完成。输出目录：%s\n', outDir);
end


function [rgb, alpha] = readImageAsRGBA(path)
    % 读取图片，并统一转为 uint8 RGB + uint8 Alpha

    [img, map, alphaRaw] = imread(path);

    % indexed image
    if ~isempty(map)
        img = ind2rgb(img, map);
        rgb = uint8(round(img * 255));
    else
        % grayscale
        if ndims(img) == 2
            img = repmat(img, [1, 1, 3]);
        end

        % 如果是 RGBA，只取前三通道作为 RGB
        if size(img, 3) > 3
            img = img(:, :, 1:3);
        end

        rgb = toUint8(img);
    end

    h = size(rgb, 1);
    w = size(rgb, 2);

    if isempty(alphaRaw)
        alpha = uint8(255 * ones(h, w));
    else
        alpha = toUint8(alphaRaw);
        if size(alpha, 3) > 1
            alpha = alpha(:, :, 1);
        end
    end
end


function out = toUint8(img)
    % 把不同类型图像转成 uint8

    if isa(img, 'uint8')
        out = img;
    elseif isa(img, 'uint16')
        out = uint8(round(double(img) / 257));
    elseif isfloat(img)
        img = max(0, min(1, img));
        out = uint8(round(img * 255));
    else
        out = uint8(img);
    end
end


function outsideMask = floodFillFromEdges(mask)
    % 从四条边开始，只寻找与边缘连通的 true 像素。
    % 使用 4 邻域，避免斜向漏进边框内部。

    [h, w] = size(mask);
    outsideMask = false(h, w);

    % 边缘种子
    seed = false(h, w);
    seed(1, :)   = mask(1, :);
    seed(h, :)   = mask(h, :);
    seed(:, 1)   = seed(:, 1) | mask(:, 1);
    seed(:, w)   = seed(:, w) | mask(:, w);

    seedIdx = find(seed);
    if isempty(seedIdx)
        return;
    end

    % 预分配队列
    queue = zeros(numel(mask), 1, 'uint32');
    head = 1;
    tail = numel(seedIdx);

    queue(1:tail) = uint32(seedIdx);
    outsideMask(seedIdx) = true;

    while head <= tail
        idx = double(queue(head));
        head = head + 1;

        [r, c] = ind2sub([h, w], idx);

        % 上
        if r > 1
            n = idx - 1;
            if mask(n) && ~outsideMask(n)
                tail = tail + 1;
                queue(tail) = uint32(n);
                outsideMask(n) = true;
            end
        end

        % 下
        if r < h
            n = idx + 1;
            if mask(n) && ~outsideMask(n)
                tail = tail + 1;
                queue(tail) = uint32(n);
                outsideMask(n) = true;
            end
        end

        % 左
        if c > 1
            n = idx - h;
            if mask(n) && ~outsideMask(n)
                tail = tail + 1;
                queue(tail) = uint32(n);
                outsideMask(n) = true;
            end
        end

        % 右
        if c < w
            n = idx + h;
            if mask(n) && ~outsideMask(n)
                tail = tail + 1;
                queue(tail) = uint32(n);
                outsideMask(n) = true;
            end
        end
    end
end


function [rgbSmall, alphaSmall] = resizeRGBA(rgb, alpha, targetSize)
    % 使用预乘 alpha 缩放，避免透明区黑色污染边缘 glow

    rgbD = double(rgb) / 255;
    alphaD = double(alpha) / 255;

    premul = rgbD .* alphaD;

    premulSmall = imresize(premul, targetSize, 'bilinear');
    alphaSmallD = imresize(alphaD, targetSize, 'bilinear');

    rgbSmallD = zeros([targetSize, 3]);

    valid = alphaSmallD > 1e-6;
    for ch = 1:3
        tmp = premulSmall(:, :, ch);
        out = zeros(targetSize);
        out(valid) = tmp(valid) ./ alphaSmallD(valid);
        rgbSmallD(:, :, ch) = out;
    end

    rgbSmallD = max(0, min(1, rgbSmallD));
    alphaSmallD = max(0, min(1, alphaSmallD));

    rgbSmall = uint8(round(rgbSmallD * 255));
    alphaSmall = uint8(round(alphaSmallD * 255));
end