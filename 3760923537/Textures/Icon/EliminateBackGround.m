function remove_black_bg_resize_icons()
    clc; clear;

    % ====== 路径设置 ======
    input_dir  = "E:\SteamLibrary\steamapps\common\RimWorld\Mods\CeleTech Arsenal - Shuttle Extension\Textures\Icon\Management";      % 改成你的原图文件夹
    output_dir = "E:\SteamLibrary\steamapps\common\RimWorld\Mods\CeleTech Arsenal - Shuttle Extension\Textures\Icon\Management";  % 改成输出文件夹

    if ~exist(output_dir, 'dir')
        mkdir(output_dir);
    end

    % ====== 参数设置 ======
    target_size = 128;

    % 黑色背景阈值。越大，去除越狠；越小，保留更多暗光晕
    black_low  = 0.015;
    black_high = 0.13;

    % 裁剪时的 alpha 阈值
    crop_alpha_threshold = 0.025;

    % 图标四周留白比例
    padding_ratio = 0.08;

    % ====== 批量读取 ======
    files = [
        dir(fullfile(input_dir, "*.png"));
        dir(fullfile(input_dir, "*.jpg"));
        dir(fullfile(input_dir, "*.jpeg"));
    ];

    for i = 1:numel(files)
        in_path = fullfile(files(i).folder, files(i).name);
        [~, name, ~] = fileparts(files(i).name);

        fprintf("Processing: %s\n", files(i).name);

        rgb = imread(in_path);
        rgb = im2double(rgb);

        if size(rgb, 3) == 1
            rgb = repmat(rgb, [1 1 3]);
        end

        % ====== 1. 根据亮度生成 alpha ======
        % 对霓虹图标，max 通道比 rgb2gray 更稳：
        % 红色图标不会因为红色亮度权重低而被误删。
        brightness = max(rgb, [], 3);

        alpha = smoothstep(black_low, black_high, brightness);
        alpha = min(max(alpha, 0), 1);

        % ====== 2. 黑底反抠：从 black-matte 恢复前景颜色 ======
        % 原图相当于 foreground * alpha + black * (1-alpha)
        % 所以 foreground ≈ rgb / alpha
        rgb_unmatted = rgb;
        safe_alpha = max(alpha, 1e-4);

        for c = 1:3
            rgb_unmatted(:,:,c) = rgb(:,:,c) ./ safe_alpha;
        end

        rgb_unmatted = min(max(rgb_unmatted, 0), 1);

        % alpha 很低的地方颜色无意义，置零避免边缘噪点
        for c = 1:3
            tmp = rgb_unmatted(:,:,c);
            tmp(alpha < 0.005) = 0;
            rgb_unmatted(:,:,c) = tmp;
        end

        % ====== 3. 自动裁剪图标有效区域 ======
        mask = alpha > crop_alpha_threshold;
        [ys, xs] = find(mask);

        if isempty(xs) || isempty(ys)
            warning("No foreground found: %s", files(i).name);
            continue;
        end

        x1 = min(xs); x2 = max(xs);
        y1 = min(ys); y2 = max(ys);

        rgb_crop   = rgb_unmatted(y1:y2, x1:x2, :);
        alpha_crop = alpha(y1:y2, x1:x2);

        % ====== 4. 等比例缩放到 128 内部 ======
        h = size(rgb_crop, 1);
        w = size(rgb_crop, 2);

        usable_size = round(target_size * (1 - 2 * padding_ratio));
        scale = usable_size / max(h, w);

        new_h = max(1, round(h * scale));
        new_w = max(1, round(w * scale));

        rgb_resize = imresize(rgb_crop, [new_h, new_w], 'lanczos3');
        alpha_resize = imresize(alpha_crop, [new_h, new_w], 'lanczos3');
        alpha_resize = min(max(alpha_resize, 0), 1);

        % ====== 5. 放入 128x128 透明画布 ======
        canvas_rgb = zeros(target_size, target_size, 3);
        canvas_alpha = zeros(target_size, target_size);

        y_start = floor((target_size - new_h) / 2) + 1;
        x_start = floor((target_size - new_w) / 2) + 1;

        y_end = y_start + new_h - 1;
        x_end = x_start + new_w - 1;

        canvas_rgb(y_start:y_end, x_start:x_end, :) = rgb_resize;
        canvas_alpha(y_start:y_end, x_start:x_end) = alpha_resize;

        % ====== 6. 输出透明 PNG ======
        out_path = fullfile(output_dir, name + "_128.png");
        imwrite(canvas_rgb, out_path, 'Alpha', canvas_alpha);
    end

    fprintf("Done. Output: %s\n", output_dir);
end


function y = smoothstep(edge0, edge1, x)
    t = (x - edge0) ./ max(edge1 - edge0, eps);
    t = min(max(t, 0), 1);
    y = t .* t .* (3 - 2 .* t);
end