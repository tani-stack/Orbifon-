/**
 * Production-Grade Logger with Winston
 * Logs to console, file, and external services (Logflare)
 */

import winston from 'winston';
import ElasticsearchTransport from 'winston-elasticsearch';

const levels = {
  error: 0,
  warn: 1,
  info: 2,
  http: 3,
  debug: 4,
};

const colors = {
  error: 'red',
  warn: 'yellow',
  info: 'green',
  http: 'magenta',
  debug: 'white',
};

winston.addColors(colors);

const format = winston.format.combine(
  winston.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss:ms' }),
  winston.format.errors({ stack: true }),
  winston.format.splat(),
  winston.format.json(),
  winston.format.printf(
    (info) =>
      `${info.timestamp} ${info.level} [${info.label}]: ${info.message}`
  )
);

const transports = [
  // Console output
  new winston.transports.Console({
    format: winston.format.combine(
      winston.format.colorize({ all: true }),
      format
    ),
  }),

  // File for all logs
  new winston.transports.File({
    filename: 'logs/combined.log',
    format: format,
  }),

  // File for errors only
  new winston.transports.File({
    filename: 'logs/error.log',
    level: 'error',
    format: format,
  }),
];

// Add Elasticsearch transport for production
if (process.env.NODE_ENV === 'production') {
  transports.push(
    new ElasticsearchTransport({
      level: 'info',
      clientOpts: {
        node: process.env.ELASTICSEARCH_URL || 'http://elasticsearch:9200',
        auth: {
          username: 'elastic',
          password: process.env.ELASTIC_PASSWORD || 'changeme',
        },
      },
      index: 'orbifon-logs',
      transformer: (logData) => {
        return {
          '@timestamp': new Date().toISOString(),
          message: logData.message,
          severity: logData.level,
          fields: logData.meta,
        };
      },
    })
  );
}

const logger = winston.createLogger({
  level: process.env.LOG_LEVEL || 'info',
  levels,
  format,
  defaultMeta: { service: 'orbifon-api' },
  transports,
});

export default logger;
