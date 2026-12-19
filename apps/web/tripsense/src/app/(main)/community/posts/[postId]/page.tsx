import type { Metadata } from "next";
import { siteConfig } from "@/config/site";
import { PostDetailScreen } from "@/features/social-post";
import { publicPostUrl } from "@/features/social-post/utils/facebook-share";

type Props = { params: Promise<{ postId: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const url = publicPostUrl((await params).postId);
  if (!url) return {};

  // The post is session-protected. Even authenticated requests get generic tags.
  return {
    alternates: { canonical: url },
    openGraph: {
      type: "website",
      url,
      title: siteConfig.name,
      description: siteConfig.description,
      images: [new URL("/images/tripsense-logo.png", url)],
    },
  };
}

export default async function PostDetailPage({ params }: Props) {
  return <PostDetailScreen postId={(await params).postId} />;
}
