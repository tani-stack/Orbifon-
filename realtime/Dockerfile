FROM node:22-alpine

WORKDIR /app

COPY package.json .
COPY bin/orbifon_workspace_server.cjs ./bin/

RUN npm install ws

EXPOSE 8080

CMD ["node", "bin/orbifon_workspace_server.cjs"]
