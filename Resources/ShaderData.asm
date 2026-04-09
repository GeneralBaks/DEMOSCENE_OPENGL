vertexShader dd ?

VertexShaderSource: db\
"#version 330 core",0Ah,\
"layout (location = 0) in vec3 aPos;",\
"layout (location = 1) in vec2 aTexCoord;",\
"uniform mat4 MVPMtrx;",\
"out vec2 TexCoord;",\
"void main()",\
"{",\
"   gl_Position = MVPMtrx * vec4(aPos, 1.0);",\
"   TexCoord = aTexCoord;",\
"}",0
vertexShaderPtr dd VertexShaderSource

fragmentShader dd ?
FragmentShaderSource: db\
"#version 330 core",0Ah,\
"out vec4 FragColor;",\
"in vec2 TexCoord;",\
"uniform sampler2D texture1;",\
"uniform sampler2D texture2;",\
"uniform float percent;",\
"void main()",\
"{",\
"   FragColor = mix(texture(texture1,vec2(2.0 * TexCoord.x,2.0 * TexCoord.y)),",\
"texture(texture2, vec2(2.0 * TexCoord.x, 2.0 * TexCoord.y)), percent);",\
"}",0 
fragmentShaderPtr dd FragmentShaderSource

vertexOffset dd 0

ShaderErrorInfo db SHADER_ERROR_INFO_LEN dup(0)
isShaderSuccess db TRUE
shaderProgram dd NULL