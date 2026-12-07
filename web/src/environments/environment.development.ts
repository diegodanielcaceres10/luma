import { Environment } from './environment.model';

/**
 * Replaces `environment.ts` in the `development` configuration: the Render
 * deployment, `ng serve` and the unit tests.
 * Everything here ships in the public bundle: never add secrets.
 */
export const environment: Environment = {
  production: false,
  siteUrl: 'https://luma-landing-dev.onrender.com/',
  analytics: {
    // Keeps development visits out of the production reports.
    measurementId: '',
    enabled: false,
  },
};
