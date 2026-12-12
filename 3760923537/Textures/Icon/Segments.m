function Segments()
    inputFile = "Icon1_transparent.png";

    % 这张图是 16 个 icon
    iconNames = [
        "power_output"
        "shield"
        "cargo"
        "battery"

        "load_cargo"
        "task_queue"
        "view_switch"
        "launch"

        "cockpit"
        "power_section"
        "support_section"
        "weapon_section"

        "cargo_section"
        "living_section"
        "optional_section"
        "universal_module_plus"
    ];

    iconCount = numel(iconNames);
    rowCount = 4;

    outputSize = 256;
    paddingRatio = 0.22;

    alphaThreshold = 5;

    [img, ~, alpha] = imread(inputFile);

    if size(img, 3) == 1
        img = repmat(img, 1, 1, 3);
    end

    [h, w, ~] = size(img);

    % 如果没有 alpha，就按亮度从黑底图里生成 alpha
    if isempty(alpha)
        imgDouble = im2double(img);
        gray = rgb2gray(imgDouble);

        low = 0.03;
        high = 0.35;

        alphaDouble = (gray - low) / (high - low);
        alphaDouble = max(0, min(1, alphaDouble));
        alphaDouble = alphaDouble .^ 0.85;

        alpha = uint8(round(alphaDouble * 255));
    end

    % 前景像素：有 alpha 的地方就是白色图案
    mask = alpha > alphaThreshold;

    % 去掉极小噪点
    mask = bwareaopen(mask, 6);

    [ys, xs] = find(mask);
    points = double([xs, ys]);

    if size(points, 1) < iconCount
        error("前景像素太少，无法聚类。请检查 alpha 或输入图。");
    end

    rng(1);

    opts = statset("MaxIter", 1000, "Display", "off");

    % 对白色像素坐标聚类
    [labels, centers] = kmeans( ...
        points, ...
        iconCount, ...
        "Replicates", 20, ...
        "Start", "plus", ...
        "Options", opts);

    boxes = zeros(iconCount, 4);
    realCenters = zeros(iconCount, 2);

    for k = 1:iconCount
        idx = labels == k;

        kx = xs(idx);
        ky = ys(idx);

        minX = min(kx);
        maxX = max(kx);
        minY = min(ky);
        maxY = max(ky);

        boxes(k, :) = [minX, minY, maxX, maxY];

        % 用外接框中心作为真实中心，比 kmeans 中心更适合裁图
        realCenters(k, :) = [
            (minX + maxX) / 2, ...
            (minY + maxY) / 2
        ];
    end

    % 根据中心点排序：先按行，再按列
    order = sort_clusters_by_center(realCenters, rowCount);

    for i = 1:iconCount
        clusterId = order(i);
        name = iconNames(i);

        clusterAlpha = zeros(h, w, "uint8");

        idx = labels == clusterId;
        px = xs(idx);
        py = ys(idx);

        linearIndex = sub2ind([h, w], py, px);
        clusterAlpha(linearIndex) = alpha(linearIndex);

        box = boxes(clusterId, :);
        center = realCenters(clusterId, :);

        [outRgb, outAlpha] = crop_cluster_to_square( ...
            clusterAlpha, box, center, outputSize, paddingRatio);

        outputName = name + ".png";
        imwrite(outRgb, outputName, "Alpha", outAlpha);

        fprintf("Exported %-24s  center=(%.1f, %.1f)\n", ...
            outputName, center(1), center(2));
    end
end

function order = sort_clusters_by_center(centers, rowCount)
    % centers(:,1) = x
    % centers(:,2) = y

    yValues = centers(:, 2);

    rng(1);
    rowLabels = kmeans(yValues, rowCount, "Replicates", 20, "Start", "plus");

    rowMeanY = zeros(rowCount, 1);
    for r = 1:rowCount
        rowMeanY(r) = mean(yValues(rowLabels == r));
    end

    [~, rowOrder] = sort(rowMeanY, "ascend");

    order = [];

    for i = 1:rowCount
        rowId = rowOrder(i);

        indices = find(rowLabels == rowId);
        [~, xOrder] = sort(centers(indices, 1), "ascend");

        order = [order; indices(xOrder)];
    end
end

function [outRgb, outAlpha] = crop_cluster_to_square(clusterAlpha, box, center, outputSize, paddingRatio)
    [h, w] = size(clusterAlpha);

    minX = box(1);
    minY = box(2);
    maxX = box(3);
    maxY = box(4);

    iconW = maxX - minX + 1;
    iconH = maxY - minY + 1;

    side = max(iconW, iconH);
    side = ceil(side * (1 + paddingRatio * 2));

    cx = center(1);
    cy = center(2);

    x1 = round(cx - side / 2);
    y1 = round(cy - side / 2);
    x2 = x1 + side - 1;
    y2 = y1 + side - 1;

    cropAlpha = zeros(side, side, "uint8");

    srcX1 = max(1, x1);
    srcY1 = max(1, y1);
    srcX2 = min(w, x2);
    srcY2 = min(h, y2);

    dstX1 = srcX1 - x1 + 1;
    dstY1 = srcY1 - y1 + 1;
    dstX2 = dstX1 + (srcX2 - srcX1);
    dstY2 = dstY1 + (srcY2 - srcY1);

    cropAlpha(dstY1:dstY2, dstX1:dstX2) = clusterAlpha(srcY1:srcY2, srcX1:srcX2);

    outAlpha = imresize(cropAlpha, [outputSize, outputSize], "bicubic");

    % 输出为纯白 icon
    outRgb = uint8(255 * ones(outputSize, outputSize, 3, "uint8"));
end