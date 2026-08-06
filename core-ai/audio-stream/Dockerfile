FROM denoland/deno:1.46.3

WORKDIR /app

COPY index.ts .

EXPOSE 8001

CMD ["run", "--allow-net", "--allow-env", "index.ts"]
