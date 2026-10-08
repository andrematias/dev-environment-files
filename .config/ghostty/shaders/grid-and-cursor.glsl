void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    // 1. Map texture coordinates to capture the terminal interface
    vec2 uv = fragCoord / iResolution.xy;
    vec4 terminalContent = texture(iChannel0, uv);

    // 2. Generate the 20px background grid
    float gridSize = 20.0;
    float thickness = 1.0;
    vec2 gridLines = step(gridSize - thickness, mod(fragCoord, vec2(gridSize)));
    float isGridPixel = max(gridLines.x, gridLines.y);
    vec4 gridLineColor = vec4(1.0, 1.0, 1.0, 1.0) * (isGridPixel * 0.05);

    // 3. Neovide-style Elastic Motion Track
    vec2 currentPos = iCurrentCursor.xy;
    vec2 prevPos = iPreviousCursor.xy;

    // Define animation duration (0.12 seconds matches Neovide's spring look)
    float duration = 0.12; 
    float progress = clamp((iTime - iTimeCursorChange) / duration, 0.0, 1.0);
    
    // Smooth easing interpolation function (Cubic Ease Out)
    float easeProgress = 1.0 - pow(1.0 - progress, 3.0);

    // Interpolate a lag position that chases the real cursor
    vec2 trailLagPos = mix(prevPos, currentPos, easeProgress);

    // Calculate a bounding box segment between where the cursor is and where it was
    // This forms the directional "smear" shape when jumping between cells
    float distToCurrent = distance(fragCoord, currentPos);
    float distToTrail = distance(fragCoord, trailLagPos);
    
    // Compute distance to the line segment linking the two points
    vec2 ba = currentPos - trailLagPos;
    vec2 pa = fragCoord - trailLagPos;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    float distToSegment = distance(fragCoord, trailLagPos + ba * h);

    // Calculate trail thickness (stretches based on distance)
    float motionDistance = distance(currentPos, prevPos);
    float adaptiveRadius = mix(12.0, 6.0, easeProgress); // Shrinks as it approaches its rest state
    
    // Draw the actual trail smear alpha mask
    float trailIntensity = smoothstep(adaptiveRadius + 4.0, adaptiveRadius, distToSegment);
    // Dim the trail strength as time progresses so it naturally decays behind the cursor
    trailIntensity *= (1.0 - progress * 0.7);

    // Define a cool theme color matching your cursor color or a custom tint
    vec4 cursorTrailEffect = vec4(0.0, 0.5, 1.0, 1.0) * (trailIntensity * 0.40);

    // 4. Output: Render everything combined cleanly
    fragColor = terminalContent + gridLineColor + cursorTrailEffect;
}
