

/**
 * Signed distance function for a sphere 
 * samplePoint: the center of the sphere
 * radius: the radius of the sphere
 */
float sphereSDF(vec3 samplePoint, float radius) {
    return length(samplePoint) - radius;
}

/**
 * Signed distance function describing the scene.
 */
float sceneSDF(vec3 samplePoint) {
    return sphereSDF(samplePoint, 1.0);
}

/**
 * Return the shortest distance from the camera position to the scene surface along
 * the marching direction. If no part of the surface is found between start and end,
 * return end.
 * 
 * cameraPosition: the camera position, acting as the origin of the ray
 * marchingDirection: the normalized direction to march in
 * start: the starting distance away from the camera
 * end: the max distance away from the camera to march before giving up
 */
float rayMarch(vec3 cameraPosition, vec3 marchingDirection, float start, float end) {
    float depth = start;
    for (int i = 0; i < 200; i++) {
        float dist = sceneSDF(cameraPosition + depth * marchingDirection);
        if (dist < 0.0001) {
			return depth;
        }
        depth += dist;
        if (depth >= end) {
            return end;
        }
    }
    return end;
}
            

/**
 * Return the normalized direction to march in from the camera position for a single pixel.
 * 
 * fieldOfView: vertical field of view in degrees
 * size: resolution of the output image
 * fragCoord: the x,y coordinate of the pixel in the output image
 */
vec3 rayDirection(float fieldOfView, vec2 size, vec2 fragCoord) {
    vec2 xy = fragCoord - size / 2.0;
    float z = size.y / tan(radians(fieldOfView) / 2.0); //z is the distance from the camera to the image plane (tan(fov/2) = (size.y/2) / z)
    return normalize(vec3(xy, -z));
}


void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
	vec3 dir = rayDirection(45.0, iResolution.xy, fragCoord);
    vec3 cameraPosition = vec3(0.0, 0.0, 8.0);
    float dist = rayMarch(cameraPosition, dir, 0.0, 100.0);
    
    if (dist > 100.0 - 0.0001) {
        // Didn't hit anything
        fragColor = vec4(0.0, 0.0, 0.0, 0.0);
		return;
    }
    
    fragColor = vec4(1.0, 1.0, 0.0, 1.0); //sample color
}