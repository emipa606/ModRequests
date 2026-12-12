function extract_icon2_row_cluster(inputFile)
    if nargin < 1
        inputFile = "Icon2_transparent.png";
    end

    % 每行 icon 数量：从上到下
    rowCounts = [5, 5, 5, 4, 7];

    % 按视觉顺序：从上到下、从左到右
    iconNames = [
        "landing_stabilizer"
        "cargo_loader"
        "navigation_computer"
        "power_regulator"
        "medical_bay"

        "communication_module"
        "scanner_module"
        "shield_module"
        "workbench_module"
        "refrigerated_cargo"

        "fire_control_radar"
        "main_control_slot"
        "navigation_slot"
        "communication_slot"
        "sensor_slot"

        "auxiliary_slot"
        "expansion_slot"
        "data_link_slot"
        "redundant_system_slot"

        "warning"
        "info"
        "remove"
        "replace"
        "disable"
        "restore"
        "install"
    ];

    outputSize = 256;

    % 第二张图的 icon 本来更小，所以每行可以用不同缩放比例。
    % 如果你想图标更大，把这些值整体调高。
    fitRatioByRow = [0.64, 0.64, 0.62, 0.58, 0.48];

    alphaThreshold = 5;

    [img, ~, alpha] = imread(inputFile);

    if size(img, 3) == 1
        img = repmat(img, 1, 1, 3);
    end

    [h, w, ~] = size(img);

    % 如果没有 Alpha，就从黑底白线图生成 Alpha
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

    mask = alpha > alphaThreshold;

    % 去掉极小噪点，不要设太高，否则小图标细节可能被删
    mask = bwareaopen(mask, 2);

    [allY, allX] = find(mask);

    numRows = numel(rowCounts);
    expectedTotal = sum(rowCounts);

    if numel(iconNames) ~= expectedTotal
        error("iconNames 数量和 rowCounts 总数不一致。");
    end

    rng(1);
    opts = statset("MaxIter", 1000, "Display", "off");

    % ================
    % Step 1：只按 y 聚类，找出 5 行中心
    % ================
    [~, rowCenters] = kmeans( ...
        double(allY), ...
        numRows, ...
        "Replicates", 30, ...
        "Start", "plus", ...
        "Options", opts);

    rowCenters = sort(rowCenters, "ascend");

    % 用相邻行中心的中点作为行边界
    rowEdges = zeros(numRows + 1, 1);
    rowEdges(1) = 1;
    rowEdges(end) = h;

    for r = 1:numRows - 1
        rowEdges(r + 1) = round((rowCenters(r) + rowCenters(r + 1)) / 2);
    end

    % 调试记录
    debugName = strings(expectedTotal, 1);
    debugRow = zeros(expectedTotal, 1);
    debugCol = zeros(expectedTotal, 1);
    debugCenterX = zeros(expectedTotal, 1);
    debugCenterY = zeros(expectedTotal, 1);
    debugX1 = zeros(expectedTotal, 1);
    debugY1 = zeros(expectedTotal, 1);
    debugX2 = zeros(expectedTotal, 1);
    debugY2 = zeros(expectedTotal, 1);

    % 调试预览：黑底 + 白图标 + 红框
    debugImg = zeros(h, w, 3, "uint8");
    debugImg(:, :, 1) = alpha;
    debugImg(:, :, 2) = alpha;
    debugImg(:, :, 3) = alpha;

    nameIndex = 1;

    % ================
    % Step 2：每一行单独按 x 聚类
    % ================
    for r = 1:numRows
        y1 = max(1, rowEdges(r));
        y2 = min(h, rowEdges(r + 1));

        rowMask = mask(y1:y2, :);
        [rowLocalY, rowX] = find(rowMask);

        k = rowCounts(r);

        if numel(rowX) < k
            error("第 %d 行前景像素太少，无法聚类成 %d 个 icon。", r, k);
        end

        [~, xCenters] = kmeans( ...
            double(rowX), ...
            k, ...
            "Replicates", 30, ...
            "Start", "plus", ...
            "Options", opts);

        xCenters = sort(xCenters, "ascend");

        % 用相邻 x 中心的中线作为 icon 左右边界
        xEdges = zeros(k + 1, 1);

        rowMinX = max(1, min(rowX) - 8);
        rowMaxX = min(w, max(rowX) + 8);

        xEdges(1) = rowMinX;
        xEdges(end) = rowMaxX;

        for c = 1:k - 1
            xEdges(c + 1) = round((xCenters(c) + xCenters(c + 1)) / 2);
        end

        % ================
        % Step 3：每个区域内精确提取 alpha 并输出
        % ================
        for c = 1:k
            x1 = max(1, round(xEdges(c)));
            x2 = min(w, round(xEdges(c + 1)));

            roiAlpha = alpha(y1:y2, x1:x2);
            roiMask = roiAlpha > alphaThreshold;

            if ~any(roiMask(:))
                warning("第 %d 行第 %d 个区域为空，跳过。", r, c);
                nameIndex = nameIndex + 1;
                continue;
            end

            [localYs, localXs] = find(roiMask);

            tightX1 = min(localXs);
            tightX2 = max(localXs);
            tightY1 = min(localYs);
            tightY2 = max(localYs);

            tightAlpha = roiAlpha(tightY1:tightY2, tightX1:tightX2);

            fitRatio = fitRatioByRow(r);

            [outRgb, outAlpha] = put_icon_into_256(tightAlpha, outputSize, fitRatio);

            outName = iconNames(nameIndex) + ".png";
            imwrite(outRgb, outName, "Alpha", outAlpha);

            globalX1 = x1 + tightX1 - 1;
            globalX2 = x1 + tightX2 - 1;
            globalY1 = y1 + tightY1 - 1;
            globalY2 = y1 + tightY2 - 1;

            centerX = (globalX1 + globalX2) / 2;
            centerY = (globalY1 + globalY2) / 2;

            fprintf("Exported %-28s row=%d col=%d center=(%.1f, %.1f)\n", ...
                outName, r, c, centerX, centerY);

            debugName(nameIndex) = iconNames(nameIndex);
            debugRow(nameIndex) = r;
            debugCol(nameIndex) = c;
            debugCenterX(nameIndex) = centerX;
            debugCenterY(nameIndex) = centerY;
            debugX1(nameIndex) = globalX1;
            debugY1(nameIndex) = globalY1;
            debugX2(nameIndex) = globalX2;
            debugY2(nameIndex) = globalY2;

            debugImg = draw_red_rect(debugImg, globalX1, globalY1, globalX2, globalY2);

            nameIndex = nameIndex + 1;
        end
    end

    % 输出调试表，方便检查命名和中心点
    n = nameIndex - 1;

    T = table( ...
        cellstr(debugName(1:n)), ...
        debugRow(1:n), ...
        debugCol(1:n), ...
        debugCenterX(1:n), ...
        debugCenterY(1:n), ...
        debugX1(1:n), ...
        debugY1(1:n), ...
        debugX2(1:n), ...
        debugY2(1:n), ...
        'VariableNames', { ...
            'Name', ...
            'Row', ...
            'Col', ...
            'CenterX', ...
            'CenterY', ...
            'X1', ...
            'Y1', ...
            'X2', ...
            'Y2' ...
        } ...
    );
    
    writetable(T, 'icon2_extract_debug.csv');
    imwrite(debugImg, "icon2_extract_debug.png");

    fprintf("Debug files saved: icon2_extract_debug.csv, icon2_extract_debug.png\n");
end


function [outRgb, outAlpha] = put_icon_into_256(iconAlpha, outputSize, fitRatio)
    iconMask = iconAlpha > 5;

    if ~any(iconMask(:))
        outRgb = uint8(255 * ones(outputSize, outputSize, 3, "uint8"));
        outAlpha = uint8(zeros(outputSize, outputSize));
        return;
    end

    [ys, xs] = find(iconMask);

    iconAlpha = iconAlpha(min(ys):max(ys), min(xs):max(xs));

    iconH = size(iconAlpha, 1);
    iconW = size(iconAlpha, 2);

    side = max(iconH, iconW);

    squareAlpha = zeros(side, side, "uint8");

    xOffset = floor((side - iconW) / 2) + 1;
    yOffset = floor((side - iconH) / 2) + 1;

    squareAlpha(yOffset:yOffset+iconH-1, xOffset:xOffset+iconW-1) = iconAlpha;

    targetSide = round(outputSize * fitRatio);

    resizedAlpha = imresize(squareAlpha, [targetSide, targetSide], "bicubic");

    outAlpha = zeros(outputSize, outputSize, "uint8");

    pasteX = floor((outputSize - targetSide) / 2) + 1;
    pasteY = floor((outputSize - targetSide) / 2) + 1;

    outAlpha(pasteY:pasteY+targetSide-1, pasteX:pasteX+targetSide-1) = resizedAlpha;

    outRgb = uint8(255 * ones(outputSize, outputSize, 3, "uint8"));
end


function img = draw_red_rect(img, x1, y1, x2, y2)
    [h, w, ~] = size(img);

    x1 = max(1, min(w, round(x1)));
    x2 = max(1, min(w, round(x2)));
    y1 = max(1, min(h, round(y1)));
    y2 = max(1, min(h, round(y2)));

    thickness = 2;

    for t = 0:thickness-1
        yy1 = max(1, y1 + t);
        yy2 = min(h, y2 - t);
        xx1 = max(1, x1 + t);
        xx2 = min(w, x2 - t);

        img(yy1, xx1:xx2, 1) = 255;
        img(yy1, xx1:xx2, 2) = 0;
        img(yy1, xx1:xx2, 3) = 0;

        img(yy2, xx1:xx2, 1) = 255;
        img(yy2, xx1:xx2, 2) = 0;
        img(yy2, xx1:xx2, 3) = 0;

        img(yy1:yy2, xx1, 1) = 255;
        img(yy1:yy2, xx1, 2) = 0;
        img(yy1:yy2, xx1, 3) = 0;

        img(yy1:yy2, xx2, 1) = 255;
        img(yy1:yy2, xx2, 2) = 0;
        img(yy1:yy2, xx2, 3) = 0;
    end
end