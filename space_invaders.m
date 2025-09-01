% Space Invaders (simple) - MATLAB
% Controls: A/D or Left/Right arrows to move horizontally
%           W or PageUp to move up, S or PageDown to move down (optional)
%           Space or J to shoot
% Save this file as `space_invaders.m` and run by typing `space_invaders` in MATLAB.

function space_invaders
    close all;
    rng('shuffle');

    % Game settings
    figW = 800; figH = 600;
    shipW = 40; shipH = 12;
    enemyCols = 8; enemyRows = 4;
    enemyW = 36; enemyH = 18; enemySpacingX = 10; enemySpacingY = 12;
    enemySpeed = 0.6; % pixels per frame (will scale with difficulty)
    bulletSpeed = 8;
    enemyBulletSpeed = 3.5;
    fireDelay = 0.4; % seconds between player shots
    lives = 3;

    % Initialize figure
    hFig = figure('Name','Space Invaders - MATLAB','Color','k', 'MenuBar','none', 'NumberTitle','off', ...
        'KeyPressFcn',@keyDown, 'KeyReleaseFcn',@keyUp, 'CloseRequestFcn',@onClose);
    hAx = axes('Parent',hFig,'Position',[0 0 1 1],'XLim',[0 figW],'YLim',[0 figH], 'Color','k', 'XTick',[], 'YTick',[]);
    axis manual; hold on;

    % Game state
    state.shipX = figW/2; state.shipY = 60; state.shipW = shipW; state.shipH = shipH;
    state.moveLeft = false; state.moveRight = false; state.moveUp=false; state.moveDown=false; state.fire=false; state.lastFire= -Inf;
    state.bullets = []; % struct array with x,y
    state.enemyBullets = [];
    state.score = 0; state.lives = lives; state.level = 1;
    state.running = true;

    % Create ship graphics
    state.shipPatch = patch([0 1 1 0]*shipW + (state.shipX - shipW/2), [0 0 12 12]+state.shipY - shipH/2, 'g', 'Parent', hAx);

    % Create enemies
    enemies = createEnemies(enemyCols, enemyRows, enemyW, enemyH, enemySpacingX, enemySpacingY, figW, figH);
    state.enemies = enemies;
    state.enemyDir = 1; % 1 right, -1 left
    state.enemyStepDown = 20;

    % Draw enemies
    for i=1:numel(state.enemies)
        e = state.enemies(i);
        state.enemies(i).hPatch = rectangle('Position',[e.x-e.w/2, e.y-e.h/2, e.w, e.h],'Curvature',0.2,'FaceColor',[0.8 0.2 0.2],'EdgeColor','none','Parent',hAx);
    end

    % HUD
    state.scoreText = text(10, figH-20, sprintf('Score: %d', state.score), 'Color','w','FontSize',12,'FontWeight','bold','Parent',hAx);
    state.livesText = text(figW-110, figH-20, sprintf('Lives: %d', state.lives), 'Color','w','FontSize',12,'FontWeight','bold','Parent',hAx);

    % Main loop
    fps = 60; frameTime = 1/fps;
    lastTime = tic;
    while state.running
        dt = toc(lastTime); lastTime = tic;

        % Update input
        moveSpeed = 280 * frameTime; % pixels per frame (approx)
        if state.moveLeft
            state.shipX = max(state.shipW/2, state.shipX - moveSpeed);
        elseif state.moveRight
            state.shipX = min(figW - state.shipW/2, state.shipX + moveSpeed);
        end
        if state.moveUp
            state.shipY = min(figH-30, state.shipY + moveSpeed);
        elseif state.moveDown
            state.shipY = max(30, state.shipY - moveSpeed);
        end

        % Fire
        if state.fire && (tocFrom(state.lastFire) > fireDelay)
            state.lastFire = tic;
            % add bullet
            b.x = state.shipX; b.y = state.shipY + shipH/2 + 6; b.h = 8; b.w = 3; b.hPatch = rectangle('Position',[b.x-b.w/2,b.y, b.w, b.h],'FaceColor','w','EdgeColor','none','Parent',hAx);
            state.bullets = [state.bullets b];
        end

        % Update bullets
        for i=numel(state.bullets):-1:1
            b = state.bullets(i);
            b.y = b.y + bulletSpeed;
            if b.y > figH
                try delete(b.hPatch); catch; end
                state.bullets(i) = [];
            else
                set(b.hPatch,'Position',[b.x-b.w/2,b.y,b.w,b.h]);
                state.bullets(i) = b;
            end
        end

        % Enemy movement: move horizontally, reverse on edge, step down
        % Compute current bounding box of alive enemies
        aliveIdx = find([state.enemies.alive]);
        if ~isempty(aliveIdx)
            xs = [state.enemies(aliveIdx).x];
            minx = min(xs) - enemyW/2; maxx = max(xs) + enemyW/2;
            % check edges
            if maxx >= figW-10 && state.enemyDir==1
                state.enemyDir = -1;
                for k=aliveIdx
                    state.enemies(k).y = state.enemies(k).y - state.enemyStepDown;
                    % update rectangle y
                    pos = get(state.enemies(k).hPatch,'Position'); pos(2) = state.enemies(k).y - state.enemies(k).h/2; set(state.enemies(k).hPatch,'Position',pos);
                end
            elseif minx <= 10 && state.enemyDir==-1
                state.enemyDir = 1;
                for k=aliveIdx
                    state.enemies(k).y = state.enemies(k).y - state.enemyStepDown;
                    pos = get(state.enemies(k).hPatch,'Position'); pos(2) = state.enemies(k).y - state.enemies(k).h/2; set(state.enemies(k).hPatch,'Position',pos);
                end
            else
                % move horizontally
                for k=aliveIdx
                    state.enemies(k).x = state.enemies(k).x + state.enemyDir*enemySpeed;
                    pos = get(state.enemies(k).hPatch,'Position'); pos(1) = state.enemies(k).x - state.enemies(k).w/2; set(state.enemies(k).hPatch,'Position',pos);
                end
            end
        end

        % Random enemy firing
        if ~isempty(aliveIdx) && rand < 0.01
            shooter = aliveIdx(randi(numel(aliveIdx)));
            eb.x = state.enemies(shooter).x; eb.y = state.enemies(shooter).y - state.enemies(shooter).h/2 - 6; eb.w=4; eb.h=8;
            eb.hPatch = rectangle('Position',[eb.x-eb.w/2, eb.y, eb.w, eb.h],'FaceColor','y','EdgeColor','none','Parent',hAx);
            state.enemyBullets = [state.enemyBullets eb];
        end

        % Update enemy bullets
        for i=numel(state.enemyBullets):-1:1
            eb = state.enemyBullets(i);
            eb.y = eb.y - enemyBulletSpeed;
            if eb.y < 0
                try delete(eb.hPatch); catch; end
                state.enemyBullets(i) = [];
            else
                set(eb.hPatch,'Position',[eb.x-eb.w/2, eb.y, eb.w, eb.h]);
                state.enemyBullets(i) = eb;
            end
        end

        % Check collisions: player bullets vs enemies
        for i=numel(state.bullets):-1:1
            b = state.bullets(i);
            for j=1:numel(state.enemies)
                e = state.enemies(j);
                if e.alive && rectOverlap([b.x-b.w/2,b.y,b.w,b.h], [e.x-e.w/2, e.y-e.h/2, e.w, e.h])
                    % hit
                    state.enemies(j).alive = false;
                    try delete(state.enemies(j).hPatch); catch; end
                    try delete(b.hPatch); catch; end
                    state.bullets(i) = [];
                    state.score = state.score + 10;
                    set(state.scoreText,'String',sprintf('Score: %d', state.score));
                    break;
                end
            end
        end

        % Check collisions: enemy bullets vs ship
        for i=numel(state.enemyBullets):-1:1
            eb = state.enemyBullets(i);
            shipRect = [state.shipX-state.shipW/2, state.shipY-state.shipH/2, state.shipW, state.shipH];
            if rectOverlap([eb.x-eb.w/2, eb.y, eb.w, eb.h], shipRect)
                % hit
                state.lives = state.lives - 1;
                set(state.livesText,'String',sprintf('Lives: %d', state.lives));
                try delete(eb.hPatch); catch; end
                state.enemyBullets(i) = [];
                % flash ship
                set(state.shipPatch,'FaceColor','r'); drawnow; pause(0.15); set(state.shipPatch,'FaceColor','g');
                if state.lives <= 0
                    gameOver('You lost', state.score);
                    return;
                end
            end
        end

        % Check if enemies reached the ship area
        for j=1:numel(state.enemies)
            if state.enemies(j).alive && (state.enemies(j).y - state.enemies(j).h/2) <= (state.shipY + 10)
                gameOver('Invaders have landed!', state.score);
                return;
            end
        end

        % Update ship graphics
        set(state.shipPatch,'XData', [0 1 1 0]*state.shipW + (state.shipX - state.shipW/2), 'YData', [0 0 12 12]+state.shipY - state.shipH/2);

        % Check win condition
        if all(~[state.enemies.alive])
            % level up / win
            msg = sprintf('Wave cleared! Score: %d', state.score);
            text(figW/2-80, figH/2, msg, 'Color','w','FontSize',16,'FontWeight','bold','Parent',hAx);
            drawnow; pause(1.2);
            % advance level: recreate enemies, increase speed
            enemySpeed = enemySpeed * 1.2;
            state.level = state.level + 1;
            state.enemies = createEnemies(enemyCols, enemyRows, enemyW, enemyH, enemySpacingX, enemySpacingY, figW, figH);
            for i=1:numel(state.enemies)
                state.enemies(i).hPatch = rectangle('Position',[state.enemies(i).x-state.enemies(i).w/2, state.enemies(i).y-state.enemies(i).h/2, state.enemies(i).w, state.enemies(i).h],'Curvature',0.2,'FaceColor',[0.8 0.2 0.2],'EdgeColor','none','Parent',hAx);
            end
        end

        drawnow limitrate;
        pause(frameTime);
    end

    function onClose(~,~)
        state.running = false;
        delete(hFig);
    end

    function t = tocFrom(ticHandle)
        if isempty(ticHandle)
            t = Inf; return;
        end
        try
            t = toc(ticHandle);
        catch
            t = Inf;
        end
    end

    function gameOver(msg, scr)
        state.running = false;
        clf(hFig);
        axes('Parent',hFig,'Position',[0 0 1 1],'XLim',[0 figW],'YLim',[0 figH],'Color','k','XTick',[],'YTick',[]);
        text(figW/2-120, figH/2+20, msg, 'Color','w','FontSize',22,'FontWeight','bold');
        text(figW/2-120, figH/2-20, sprintf('Final score: %d', scr), 'Color','w','FontSize',16);
        text(figW/2-120, figH/2-60, 'Press R to restart or Q to quit', 'Color','w','FontSize',12);
        set(hFig,'KeyPressFcn',@gameOverKeys);
    end

    function gameOverKeys(~, ev)
        if ischar(ev.Key)
            k = ev.Key;
        else
            k = '';
        end
        switch lower(k)
            case 'r'
                close(hFig); pause(0.05); space_invaders;
            case 'q'
                close(hFig);
        end
    end

    % Key handlers
    function keyDown(~, ev)
        k = ev.Key;
        switch lower(k)
            case {'a','leftarrow'}
                state.moveLeft = true;
            case {'d','rightarrow'}
                state.moveRight = true;
            case {'w','pageup','uparrow'}
                state.moveUp = true;
            case {'s','pagedown','downarrow'}
                state.moveDown = true;
            case {'space','j'}
                state.fire = true;
            case 'escape'
                state.running = false; close(hFig);
        end
    end

    function keyUp(~, ev)
        k = ev.Key;
        switch lower(k)
            case {'a','leftarrow'}
                state.moveLeft = false;
            case {'d','rightarrow'}
                state.moveRight = false;
            case {'w','pageup','uparrow'}
                state.moveUp = false;
            case {'s','pagedown','downarrow'}
                state.moveDown = false;
            case {'space','j'}
                state.fire = false;
        end
    end
end

function enemies = createEnemies(cols, rows, w, h, spacingX, spacingY, figW, figH)
    startX = (figW - (cols*(w+spacingX)-spacingX))/2 + w/2;
    topY = figH - 120;
    enemies = struct('x',[],'y',[],'w',[],'h',[],'alive',[],'hPatch',[]);
    idx = 1;
    for r=1:rows
        for c=1:cols
            x = startX + (c-1)*(w+spacingX);
            y = topY - (r-1)*(h+spacingY);
            enemies(idx).x = x;
            enemies(idx).y = y;
            enemies(idx).w = w;
            enemies(idx).h = h;
            enemies(idx).alive = true;
            enemies(idx).hPatch = [];
            idx = idx + 1;
        end
    end
end

function yes = rectOverlap(a,b)
    % a and b are [x,y,w,h]
    ax1 = a(1); ay1 = a(2); ax2 = a(1)+a(3); ay2 = a(2)+a(4);
    bx1 = b(1); by1 = b(2); bx2 = b(1)+b(3); by2 = b(2)+b(4);
    yes = ~(ax2 < bx1 || ax1 > bx2 || ay2 < by1 || ay1 > by2);
end
