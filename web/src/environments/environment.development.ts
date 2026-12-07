import { Environment } from './environment.model';

/**
 * Test deployment on Render, built with `--configuration production,render`.
 * Everything here ships in the public bundle: never add secrets.
 */
export const environment: Environment = {
  production: true,
  siteUrl: 'https://luma-landing-dev.onrender.com/',
  analytics: {
    // Keeps test visits out of the production reports.
    measurementId: '',
    enabled: false,
  },
};
