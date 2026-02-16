// =======================================================
// Progetto Computer Grafica Riccardo Olivato 5213528
// =======================================================

// =======================================================
// CONSTANTS
// =======================================================
const int MAX_MARCHING_STEPS = 255;
const float MIN_DIST = 0.0;
const float MAX_DIST = 100.0;
const float EPSILON = 0.0001;

// =======================================================
// MATERIAL ID
// =======================================================
const int MAT_PLANE = 0;
const int MAT_SPHERE_RED = 1;
const int MAT_SPHERE_GREEN = 2;
const int MAT_SPHERE_BLUE = 3;
const int MAT_BOX_YELLOW = 4;
const int MAT_CYL_CYAN = 5;
const int MAT_TORUS_ORANGE = 6;

// =======================================================
// STRUCTS
// =======================================================

struct SDFResult {
    float dist;
    int materialID;
};

/**
 * Structure describing the material properties of an object.
 * 
 * diffuse: base color of the object
 * diffuse2: secondary color for mixed materials (e.g. fresnel rim)
 * specular: color of the specular highlight
 * shininess: specular exponent (higher = smaller, sharper highlight)
 * reflectivity: how much the material reflects the environment (0.0 - 1.0)
 * transparency: how transparent the object is (0.0 - 1.0)
 * refractiveIndex: index of refraction (IoR) for bending light rays 
 * useFresnel: flag to enable fresnel effect (0.0 or 1.0)
 * fresnelPower: power of the fresnel curve (higher = effect only at edges)
 * fresnelBias: base reflectivity at 0 degrees incidence
 */
struct Material {
    vec3 diffuse;
    vec3 diffuse2;
    vec3 specular;
    float shininess;
    float reflectivity;
    float transparency;
    float refractiveIndex;
    
    // Fresnel
    float useFresnel;
    float fresnelPower;
    float fresnelBias;
};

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
    return length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0);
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
 * Signed distance function describing the scene and returning the material ID.
 * 
 * p: the point to sample
 */
SDFResult sceneSDF_ID(vec3 p) 
{
    SDFResult res;
    res.dist = MAX_DIST;
    res.materialID = MAT_PLANE;
    
    float d;

    // Spheres
    // Red sphere
    d = sphereSDF(p + vec3(1.0, 0.0, 0.0), 0.2);
    if (d < res.dist) { res.dist = d; res.materialID = MAT_SPHERE_RED; }

    // Green sphere
    d = sphereSDF(p, 0.3);
    if (d < res.dist) { res.dist = d; res.materialID = MAT_SPHERE_GREEN; }
    
    // Blue sphere
    d = sphereSDF(p - vec3(1.0, 0.0, 1.0), 0.2);
    if (d < res.dist) { res.dist = d; res.materialID = MAT_SPHERE_BLUE; }

    // Plane
    d = sdPlane(p - vec3(0.0, -1.0, 0.0), vec3(0.0, 1.0, 0.0), 0.0);
    if (d < res.dist) { res.dist = d; res.materialID = MAT_PLANE; }

    // Box (Yellow)
    d = boxSDF(p - vec3(-1.5, -0.5, 0.0), vec3(0.3));
    if (d < res.dist) { res.dist = d; res.materialID = MAT_BOX_YELLOW; }

    // Cylinder (Cyan)
    d = cylinderSDF(p - vec3(1.5, -0.5, 0.0), 0.25, 0.5);
    if (d < res.dist) { res.dist = d; res.materialID = MAT_CYL_CYAN; }

    // Torus (Orange)
    d = torusSDF(p - vec3(0.0, 0.3, -1.5), vec2(0.5, 0.15));
    if (d < res.dist) { res.dist = d; res.materialID = MAT_TORUS_ORANGE; }

    return res;
}

float sceneSDF(vec3 p) {
    return sceneSDF_ID(p).dist;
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
    vec3 n = d - vec3(sceneSDF(p - e.xyy), sceneSDF(p - e.yxy), sceneSDF(p - e.yyx));
    return normalize(n);
}


// =======================================================
// RAY MARCHING
// =======================================================

/**
 * Return the shortest distance from the camera position to the scene surface along
 * the marching direction. If no part of the surface is found between start and end,
 * return end and materialID -1.
 * 
 * cameraPosition: the camera position, acting as the origin of the ray
 * marchingDirection: the normalized direction to march in
 * start: the starting distance away from the camera
 * end: the max distance away from the camera to march before giving up
 */
SDFResult rayMarch(vec3 cameraPosition, vec3 marchingDirection, float start, float end) {
    float depth = start;
    SDFResult res;
    res.dist = end;
    res.materialID = -1;

    for (int i = 0; i < MAX_MARCHING_STEPS; i++) {
        SDFResult sceneRes = sceneSDF_ID(cameraPosition + depth * marchingDirection);
        if (sceneRes.dist < EPSILON) {
            res.dist = depth;
            res.materialID = sceneRes.materialID;
			return res;
        }
        depth += sceneRes.dist;
        if (depth >= end) {
            return res;
        }
    }
    return res;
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
// SHADOWS
// =======================================================

/**
 * Return the shadow of a point on the surface.
 * 
 * ro: the origin of the ray
 * rd: the direction of the ray
 * maxt: the maximum distance to march
 */
float computeShadows(vec3 ro, vec3 rd, float maxt)
{
    float t = 0.0;
    for(int i = 0; i < MAX_MARCHING_STEPS; i++)
    {
        float h = sceneSDF(ro + rd * t);
        if(h < EPSILON)
            return 0.0; //completely in shadow
        t += h;
        if(t > maxt)
            break;
    }
    return 1.0; //completely illuminated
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
    float shadow = computeShadows(p + N * EPSILON * 2.0, L, distToLight);

    vec3 diffuse  = diffuseColor * dotLN;
    vec3 specular = specularColor * pow(dotRV, shininess);

    return lightIntensity * shadow * (diffuse + specular);
}

Material getMaterial(int id) {
    Material m;
    // Default
    m.diffuse = vec3(1.0);
    m.specular = vec3(1.0);
    m.shininess = 10.0;
    m.reflectivity = 0.0;
    m.transparency = 0.0;
    m.refractiveIndex = 0.0;
    
    // Fresnel
    m.fresnelPower = 5.0;
    m.fresnelBias = 0.1;
    m.useFresnel = 0.0;

    if (id == MAT_PLANE) {
        m.diffuse = vec3(0.8);
        m.specular = vec3(0.1);
        m.shininess = 5.0;
        m.reflectivity = 0.2;
    } else if (id == MAT_SPHERE_RED) {
        m.diffuse = vec3(1.0, 0.0, 0.0);
        m.shininess = 20.0;
        m.transparency = 0.5;
        m.refractiveIndex = 0.5;
    } else if (id == MAT_SPHERE_GREEN) {
        m.diffuse = vec3(0.0, 1.0, 0.0);
        m.shininess = 20.0;
        m.reflectivity = 0.6;
    } else if (id == MAT_SPHERE_BLUE) {
        m.diffuse = vec3(0.0, 0.0, 1.0); 
        m.diffuse2 = vec3(0.0, 1.0, 1.0); 
        m.shininess = 20.0;
        m.reflectivity = 0.5;
        m.useFresnel = 1.0;
        m.fresnelPower = 2.0;
        m.fresnelBias = 0.1;
    } else if (id == MAT_BOX_YELLOW) {
        m.diffuse = vec3(1.0, 1.0, 0.0);
    } else if (id == MAT_CYL_CYAN) {
        m.diffuse = vec3(0.0, 1.0, 1.0);
        m.shininess = 100.0;
        m.reflectivity = 0.6;
    } else if (id == MAT_TORUS_ORANGE) {
        m.diffuse = vec3(1.0, 0.5, 0.0);
        m.shininess = 2.0;
    }
    return m;
}

/**
 * Return the color of the pixel after applying lighting.
 * 
 * p: the point on the surface
 * cameraPosition: the position of the camera
 * mat: the material of the surface
 */
vec3 computeLighting(vec3 p, vec3 cameraPosition, Material mat) {
    const vec3 ambientLight = 0.5 * vec3(1.0, 1.0, 1.0);
    vec3 color = ambientLight * mat.diffuse;
    
    vec3 lightPos = vec3(2.0 * sin(0.37), 2.0 * cos(0.37), 2.0);
    vec3 lightIntensity = vec3(0.4, 0.4, 0.4);
    
    color += phongIllumination(mat.diffuse, mat.diffuse, mat.specular, mat.shininess, p, cameraPosition, lightPos, lightIntensity);
    return color;
}

/**
 * Return the color reflected by the surface at point p.
 * It casts a secondary ray in the reflection direction.
 * 
 * p: the point on the surface
 * cameraPosition: the position of the camera (viewer)
 * mat: the material of the surface
 */
vec3 computeReflection(vec3 p, vec3 cameraPosition, Material mat) {
    if (mat.reflectivity <= 0.0) return vec3(0.0);

    vec3 N = getNormal(p);
    vec3 V = normalize(cameraPosition - p);
    vec3 reflDir = reflect(-V, N); //reflection ray direction
    
    SDFResult rHit = rayMarch(p + N * EPSILON * 2.0, reflDir, 0.0, MAX_DIST); //reflection ray
    
    vec3 reflCol = vec4(0.0, 0.0, 0.1, 0.0).rgb; // Background color
    
    if (rHit.dist < MAX_DIST - EPSILON) {
        vec3 rP = (p + N * EPSILON * 2.0) + rHit.dist * reflDir;
        Material matRef = getMaterial(rHit.materialID);
        reflCol = computeLighting(rP, p, matRef);
    }
    
    return reflCol;
}

/**
 * Return the color seen through the transparent object.
 * It refracts the ray and marches through the object's volume until exit.
 * 
 * p: the point on the surface (entry point)
 * cameraPosition: the position of the camera
 * mat: the material of the surface
 */
vec3 computeRefraction(vec3 p, vec3 cameraPosition, Material mat) {
    if (mat.transparency <= 0.0) return vec3(0.0);
    
    vec3 N = getNormal(p);
    vec3 V = normalize(cameraPosition - p);
    
    vec3 refrDir = refract(-V, N, mat.refractiveIndex); // Refract ray
    if (length(refrDir) < 0.001) refrDir = -V;

    vec3 currP = p + refrDir * EPSILON * 50.0; // Move start point slightly inside
    
    // Inner Marching: Move through the object until we exit
    for(int i = 0; i < MAX_MARCHING_STEPS/2 ; i++) { //safe number of steps
        float d = sceneSDF(currP);
        if(d > EPSILON) break; // Exited
        
        float stepSize = abs(d); //step size is the distance to the surface
        if(stepSize < EPSILON) stepSize = EPSILON * 2.0; // Ensure progress
        currP += refrDir * stepSize;
    }

    // Now march scene from the exit point
    SDFResult tHit = rayMarch(currP, refrDir, 0.0, MAX_DIST);
    
    vec3 refrCol = vec4(0.0, 0.0, 0.1, 0.0).rgb; // Background
    
    if (tHit.dist < MAX_DIST - EPSILON) {
        vec3 tP = currP + tHit.dist * refrDir;
        Material matRef = getMaterial(tHit.materialID);
        refrCol = computeLighting(tP, p, matRef);
    }
    
    return refrCol;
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
    vec3 cameraPosition = getCameraPosition(iMouse.xy, iResolution.xy);
    vec3 dir = rayDirection(45.0, iResolution.xy, fragCoord, cameraPosition, vec3(0.0, 0.0, 0.0));
    
    SDFResult hit = rayMarch(cameraPosition, dir, MIN_DIST, MAX_DIST);
    
    if (hit.dist > MAX_DIST - EPSILON) {
        // Didn't hit anything
        fragColor = vec4(0.0, 0.0, 0.1, 0.0);
		return;
    }

    vec3 p = cameraPosition + hit.dist * dir;
    Material mat = getMaterial(hit.materialID);

    // =======================================================
    // FRESNEL TERM
    // =======================================================
    // Calculate the Fresnel term based on viewing angle.
    // F_term is close to 1.0 at glancing angles (edges) and close to fresnelBias at facing angles (center).
    // This term modulates reflection, refraction, and diffuse color mixing.
    vec3 N = getNormal(p);
    vec3 V = normalize(cameraPosition - p);
    
    float F_term = 0.0;
    if (mat.useFresnel > 0.5) {
        float dotNV = clamp(dot(N, V), 0.0, 1.0);
        F_term = mat.fresnelBias + (1.0 - mat.fresnelBias) * pow(1.0 - dotNV, mat.fresnelPower);
        F_term = clamp(F_term, 0.0, 1.0);
        
        // MIX DIFFUSE COLOR
        mat.diffuse = mix(mat.diffuse, mat.diffuse2, F_term);
    }
    
    vec3 color = computeLighting(p, cameraPosition, mat);

    // =======================================================
    // REFLECTION LOGIC
    // =======================================================
    if (mat.reflectivity > 0.0) {
        vec3 reflCol = computeReflection(p, cameraPosition, mat);
        
        float refFactor = mat.reflectivity;
        if (mat.useFresnel > 0.5) {
            // Modulate reflectivity with Fresnel
            refFactor *= F_term;
        }
        
        color = mix(color, reflCol, refFactor);
    }

    // =======================================================
    // REFRACTION LOGIC
    // =======================================================
    if (mat.transparency > 0.0) {
        vec3 refrCol = computeRefraction(p, cameraPosition, mat);
        
        float transFactor = mat.transparency;
        if (mat.useFresnel > 0.5) {
            // If it reflects more at glancing angles, it transmits less
            transFactor *= (1.0 - F_term);
        }
        
        color = mix(color, refrCol, transFactor);
    }
    
    fragColor = vec4(color, 1.0);
}