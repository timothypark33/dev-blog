// @ts-check

import mdx from '@astrojs/mdx';
import sitemap from '@astrojs/sitemap';
import { defineConfig, fontProviders } from 'astro/config';

const owner = process.env.GITHUB_REPOSITORY_OWNER;
const repo = process.env.GITHUB_REPOSITORY?.split('/')[1];
const onGithubActions = process.env.GITHUB_ACTIONS === 'true';
const isUserGithubPagesRepo =
	Boolean(owner && repo) && repo.toLowerCase() === `${owner.toLowerCase()}.github.io`;

/** GitHub Pages: project site uses /repo base; user/org site username.github.io uses /. */
function githubBase() {
	if (!onGithubActions || !repo) return '/';
	if (isUserGithubPagesRepo) return '/';
	if (repo.toLowerCase() === 'blog') {
		console.warn(
			'[astro] GitHub repo name "blog" matches the /blog route and breaks URLs (…/blog/blog/…). Rename the repository (e.g. dev-blog) or use a user site repo (username.github.io).',
		);
	}
	// Trailing slash so import.meta.env.BASE_URL matches `${base}path` joins in templates.
	return `/${repo}/`;
}

/** Production site URL; override locally with PUBLIC_ASTRO_SITE. */
function siteUrl() {
	if (process.env.PUBLIC_ASTRO_SITE) return process.env.PUBLIC_ASTRO_SITE;
	if (onGithubActions && owner) return `https://${owner}.github.io`;
	return 'https://example.com';
}

// https://astro.build/config
export default defineConfig({
	site: siteUrl(),
	base: githubBase(),
	integrations: [mdx(), sitemap()],
	fonts: [
		{
			provider: fontProviders.local(),
			name: 'Atkinson',
			cssVariable: '--font-atkinson',
			fallbacks: ['sans-serif'],
			options: {
				variants: [
					{
						src: ['./src/assets/fonts/atkinson-regular.woff'],
						weight: 400,
						style: 'normal',
						display: 'swap',
					},
					{
						src: ['./src/assets/fonts/atkinson-bold.woff'],
						weight: 700,
						style: 'normal',
						display: 'swap',
					},
				],
			},
		},
	],
});
