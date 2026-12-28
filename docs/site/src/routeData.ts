import { defineRouteMiddleware } from '@astrojs/starlight/route-data';

// The header picks the section (docs, changelog); the topic list in the sidebar then offers only the
// topics of that section. A topic names its section in `attrs['data-section']` (astro.config.mjs);
// one that names none belongs to the docs.
const DEFAULT_SECTION = 'docs';

type TopicData = { attrs?: Record<string, unknown>; isCurrent: boolean };
type TopicsData = { isPageWithTopic: boolean; topics: TopicData[] };

function sectionOf(topic: TopicData): string {
	const section = topic.attrs?.['data-section'];
	return typeof section === 'string' ? section : DEFAULT_SECTION;
}

/** Narrows the sidebar's topic list to the topics of the section the current page belongs to. */
export const onRequest = defineRouteMiddleware(async (context, next) => {
	// The topics plugin fills its route data in its own middleware, which runs after this one
	await next();

	const data = (context.locals as { starlightSidebarTopics?: TopicsData }).starlightSidebarTopics;
	const current = data?.topics.find((topic) => topic.isCurrent);
	if (!data || !current) return;

	// Keep the topics of the current section
	const section = sectionOf(current);
	data.topics = data.topics.filter((topic) => sectionOf(topic) === section);

	// A list with one entry offers no choice, so the sidebar leaves it out
	if (data.topics.length < 2) data.isPageWithTopic = false;
});
