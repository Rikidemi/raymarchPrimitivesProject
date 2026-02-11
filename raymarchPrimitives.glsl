
const int MAX_MARCHING_STEPS = 255;
const float MIN_DIST = 0.0;
const float MAX_DIST = 100.0;
const float EPSILON = 0.0001;

// =======================================================
// SDF PRIMITIVE
// =======================================================

/**
 * Signed distance function for a sphere 
 * samplePoint: the point to sample
 * radius: the radius of the sphere
 */
float sphereSDF(vec3 samplePoint, float radius) {
    return length(samplePoint) - radius;
}

float sdPlane(vec3 p, vec3 n /*n: the normal of the plane*/, float h /*h: the height of the plane*/) {
    return dot(p, n) + h;
}

float boxSDF(vec3 p, vec3 b /*b: the size of the box*/) {
    vec3 d = abs(p) - b;
    return length(max(d, 0.0)) +
           min(max(d.x, max(d.y, d.z)), 0.0);
}

float cylinderSDF(vec3 p, float r /*r: the radius of the cylinder*/, float h /*h: the height of the cylinder*/) {
    vec2 d = abs(vec2(length(p.xz), p.y)) - vec2(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, 0.0));
}

float torusSDF(vec3 p, vec2 t /*t: the size of the torus*/) {
    vec2 q = vec2(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

/**
 * Signed distance function describing the scene.
 */
float sceneSDF(vec3 p) 
{

    // Spheres
    float s1 = sphereSDF(p + vec3(1.0, 0.0, 0.0), 0.2);
    float s2 = sphereSDF(p, 0.3);
    float s3 = sphereSDF(p - vec3(1.0, 0.0, 1.0), 0.2);

    // Plane
    float plane = sdPlane(p - vec3(0.0, -1.0, 0.0), vec3(0.0, 1.0, 0.0), 0.0);

    // Box
    float box = boxSDF(p - vec3(-1.5, -0.5, 0.0), vec3(0.3));

    // Cylinder
    float cyl = cylinderSDF(p - vec3(1.5, -0.5, 0.0), 0.25, 0.5);

    // Torus
    float torus = torusSDF(p - vec3(0.0, 0.3, -1.5), vec2(0.5, 0.15));

    return min(
        min(
            min(min(s1, s2), s3),
            min(box, cyl)
        ),
        min(torus, plane)
    );
}


// =======================================================
// NORMALS
// =======================================================

/**
 * Return the normal of the surface at a given point.
 * 
 * p: the point on the surface
 */
vec3 getNormal(vec3 p) {
    vec2 e = vec2(EPSILON, 0.0);
    float d = sceneSDF(p);
    vec3 n = d - vec3(
        sceneSDF(p - e.xyy),
        sceneSDF(p - e.yxy),
        sceneSDF(p - e.yyx)
    );
    return normalize(n);
}


// =======================================================
// SHADOWS
// =======================================================

/**
 * Return the soft shadow of a point on the surface.
 * 
 * ro: the origin of the ray
 * rd: the direction of the ray
 * maxt: the maximum distance to march
 */
float softShadow(vec3 ro, vec3 rd, float maxt)
{
    float t = 0.0;
    for(int i = 0; i < MAX_MARCHING_STEPS; i++)
    {
        float h = sceneSDF(ro + rd * t);
        if(h < EPSILON)
            return 0.0; // completamente in ombra
        t += h;
        if(t > maxt)
            break;
    }
    return 1.0; // completamente illuminato
}


// =======================================================
// PHONG ILLUMINATION
// =======================================================

/**
 * Return the phong illumination of a point on the surface.
 * 
 * ambientColor: the ambient color of the surface
 * diffuseColor: the diffuse color of the surface
 * specularColor: the specular color of the surface
 * shininess: the shininess of the surface
 * p: the point on the surface
 * cameraPosition: the position of the camera
 * lightPos: the position of the light
 * lightIntensity: the intensity of the light
 */
vec3 phongIllumination(vec3 ambientColor, vec3 diffuseColor, vec3 specularColor, float shininess, vec3 p, vec3 cameraPosition, vec3 lightPos, vec3 lightIntensity) {
    vec3 N = getNormal(p);
    vec3 L = normalize(lightPos - p);
    vec3 V = normalize(cameraPosition - p);
    vec3 R = reflect(-L, N);

    float dotLN = max(dot(N, L), 0.0);
    float dotRV = max(dot(R, V), 0.0);

    float distToLight = length(lightPos - p); // distance to light
    float shadow = softShadow(
        p + N * EPSILON * 2.0, // bias
        L,
        distToLight
    );

    vec3 diffuse  = diffuseColor * dotLN;
    vec3 specular = specularColor * pow(dotRV, shininess);

    return lightIntensity * shadow * (diffuse + specular);
}

/**
 * Return the color of the pixel after applying lighting.
 * 
 * p: the point on the surface
 * cameraPosition: the position of the camera
 * ambientColor: the ambient color of the surface
 * diffuseColor: the diffuse color of the surface
 * specularColor: the specular color of the surface
 * shininess: the shininess of the surface
 */
vec3 computeLighting(vec3 p, vec3 cameraPosition, vec3 ambientColor, vec3 diffuseColor, vec3 specularColor, float shininess) {
    const vec3 ambientLight = 0.5 * vec3(1.0, 1.0, 1.0);
    vec3 color = ambientLight * ambientColor;
    
    vec3 lightPos = vec3(2.0 * sin(0.37),
                          2.0 * cos(0.37),
                          2.0);
    vec3 lightIntensity = vec3(0.4, 0.4, 0.4);
    
    color += phongIllumination(ambientColor, diffuseColor, specularColor, shininess, p, cameraPosition,
                                  lightPos,
                                  lightIntensity);
    return color;
}


// =======================================================
// RAY MARCHING
// =======================================================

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
    for (int i = 0; i < MAX_MARCHING_STEPS; i++) {
        float dist = sceneSDF(cameraPosition + depth * marchingDirection);
        if (dist < EPSILON) {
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
 * cameraPos: the position of the camera
 * target: the point the camera is looking at
 */
vec3 rayDirection(float fieldOfView, vec2 size, vec2 fragCoord, vec3 cameraPos, vec3 target) {
    vec2 xy = fragCoord - size / 2.0;
    float z = size.y / tan(radians(fieldOfView) / 2.0);
    
    //compute the direction of the ray
    vec3 forward = normalize(target - cameraPos);
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), forward));
    vec3 up = cross(forward, right);
    
    return normalize(xy.x * right + xy.y * up + z * forward);
}


// =======================================================
// CAMERA POSITION
// =======================================================

/**
 * Return the position of the camera.
 * 
 * mouse: the position of the mouse
 * resolution: the resolution of the output image
 */
vec3 getCameraPosition(vec2 mouse, vec2 resolution) {
    float radius = 8.0;//origin distance from the camera
    
    vec2 m = mouse / resolution;//mouse position normalized
    
    if (m.x < 0.001 && m.y < 0.001) m = vec2(0.9, 0.6); //default mouse position

    float theta = -m.x * 6.28;
    float phi = 1.0;
    
    radius = mix(15.0, 2.0, m.y);//zoom

    return vec3(
        radius * sin(phi) * cos(theta),
        radius * cos(phi),
        radius * sin(phi) * sin(theta)
    );
}


void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec3 ambientColor = vec3(0.0, 0.0, 0.0);
    vec3 diffuseColor = vec3(1.0, 1.0 ,0.0);
    vec3 specularColor = vec3(1.0, 1.0, 1.0);
    float shininess = 5.0;
    
    vec3 cameraPosition = getCameraPosition(iMouse.xy, iResolution.xy);
    vec3 dir = rayDirection(45.0, iResolution.xy, fragCoord, cameraPosition, vec3(0.0, 0.0, 0.0));
    
    float dist = rayMarch(cameraPosition, dir, MIN_DIST, MAX_DIST);
    
    if (dist > MAX_DIST - EPSILON) {
        // Didn't hit anything
        fragColor = vec4(0.0, 0.0, 0.1, 0.0);
		return;
    }
    
    vec3 p = cameraPosition + dist * dir;
    vec3 color = computeLighting(p, cameraPosition, ambientColor, diffuseColor, specularColor, shininess);
    
    fragColor = vec4(color, 1.0);
}